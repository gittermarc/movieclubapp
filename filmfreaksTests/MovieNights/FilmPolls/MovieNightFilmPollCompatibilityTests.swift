import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollCompatibilityTests {
    @Test func unknownPollKindAndBallotPayloadRemainLosslessAtTheStrictFileBoundary() async throws {
        let resources = DataSafetyResources(component: "film-poll-unknown-preservation")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let original = try FilmPollTestSupport.poll(create)
        let raw = "{\"schemaVersion\":1,\"kind\":\"future-film-kind\",\"future\":9007199254740993}"
        let future = MovieNightPoll(id: original.id, groupId: original.groupId,
            creatorID: original.creatorID, title: original.title, note: original.note,
            createdAt: original.createdAt, updatedAt: original.updatedAt,
            payload: .init(cloudString: raw), statusPayload: original.statusPayload,
            resultEventID: original.resultEventID, revision: original.revision)
        let ballotRaw = "{\"schemaVersion\":88,\"kind\":\"film\",\"state\":\"future\",\"votes\":[1,2]}"
        let futureBallot = MovieNightPollBallot(groupId: event.groupId, pollID: future.id,
            memberID: event.proposerUserId, revision: UUID(), updatedAt: PollTestSupport.now,
            payload: .init(cloudString: ballotRaw))
        var snapshot = MovieNightLocalPersistence.Snapshot.empty()
        snapshot.eventsByGroup[event.groupId] = [event]
        snapshot.pollsByGroup[event.groupId] = [future]
        snapshot.pollBallotsByGroup[event.groupId] = [futureBallot]
        try await local.commitSnapshot(snapshot)
        let fileURL = await local.fileURLForTesting()
        let before = try Data(contentsOf: fileURL)
        let loaded = try await local.loadConfirmed()
        let loadedValue = loaded.pollsByGroup[event.groupId]?.first
        let loadedPoll = try #require(loadedValue)
        #expect(loadedPoll.payload.cloudString == raw)
        #expect(loadedPoll.issue != nil)
        #expect(loaded.pollBallotsByGroup[event.groupId]?.first?.payload.cloudString == ballotRaw)
        let invalid = MovieNightPollCommand(id: future.revision, mutation: .create(future))
        await #expect(throws: MovieNightPollError.unreadable) {
            _ = try await FilmPollTestSupport.commit(invalid, actor: event.proposerUserId, to: local)
        }
        let after = try Data(contentsOf: fileURL)
        #expect(after == before)
    }

    @Test(arguments: [false, true])
    func terminalEventArrivingBeforeTheActualDiskCommitRejectsThePreparedBallot(completed: Bool) async throws {
        let resources = DataSafetyResources(component: "film-poll-disk-terminal")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await FilmPollTestSupport.seedEvent(event, in: local)
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        _ = try await FilmPollTestSupport.commit(create, actor: event.proposerUserId, to: local)
        let option = try poll.filmContent().options[0]
        let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: [option.id], now: PollTestSupport.now)
        var terminal = event
        if completed { terminal = try CompletionTestData.completed(event) }
        else { terminal.status = .cancelled }
        var changed = try await local.loadConfirmed()
        changed.eventsByGroup[event.groupId] = [terminal]
        try await local.commitSnapshot(changed)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await FilmPollTestSupport.commit(answer, actor: event.proposerUserId, to: local)
        }
        let saved = try await local.loadConfirmed()
        #expect(saved.eventsByGroup[event.groupId] == [terminal])
        #expect(saved.pollsByGroup[event.groupId] == [poll])
        #expect(saved.pollBallotsByGroup[event.groupId]?.isEmpty ?? true)
        #expect(saved.pollRecords.count == 1)
    }
}
