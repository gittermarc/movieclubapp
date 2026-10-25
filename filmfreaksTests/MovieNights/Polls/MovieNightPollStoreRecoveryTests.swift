import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollStoreRecoveryTests {
    @Test func offlineAcceptanceRebuildsTheExistingDirtyQueueAfterRestart() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false })
            await store.initialLoadTask?.value
            store.activate(context: f.movies.ratingWriteContext)
            let authority = MovieNightPlanningAuthority(movies: f.movies, users: f.users, nights: store,
                authorization: { _ in f.control.currentAuthorization() }, verify: { _ in try await f.control.verify() })
            let create = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Offline vorbereitet", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            let result = await store.performPoll(create, authority: authority, now: PollTestSupport.now)
            #expect(result == .acceptedPendingSync(create.id))
            await store.flushPendingPersistence()
            store.cloudSyncCoordinator?.cancelScheduledFlush()
            let before = try await f.local.loadConfirmed()
            #expect(before.pollRecords.count == 1)
            #expect(before.pollRecords.first?.cloudPending == true)
            #expect(transport.attempts == 0)
            let restarted = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false })
            await restarted.initialLoadTask?.value
            restarted.activate(context: f.movies.ratingWriteContext)
            let journal = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let polls = journal.filter { $0.recordType == .poll }
            #expect(polls.count == 1)
            #expect(polls.first?.pollRecords?.map(\.id) == [create.id])
            #expect(restarted.pollsByGroup[f.group]?.first?.id == before.pollsByGroup[f.group]?.first?.id)
            #expect(restarted.pollRecords.first?.cloudPending == true)
            #expect(transport.attempts == 0)
            restarted.cloudSyncCoordinator?.cancelScheduledFlush()
            await restarted.flushPendingPersistence()
        }
    }

    @Test func pollCreateVoteEditAndCancelPreserveAllMovieRatingDraftAndCompletionBytes() async throws {
        let f = try CompletionStoreFixture()
        try await f.prepare()
        let completed = try CompletionTestData.completed(f.event)
        var opaque = f.event
        opaque.id = UUID()
        opaque.completionPayload = .init(cloudString: "{\"schemaVersion\":77,\"future\":[1,2,3]}")
        let nightHistory = [completed, opaque]
        f.nights.eventsByGroup[f.event.groupId] = nightHistory
        f.nights.persist()
        await f.nights.flushPendingPersistence()
        let protected = try await CompletionProtectedData.prepare(f)
        let watched = f.movies.movies
        let backlog = f.movies.backlogMovies
        let files = try f.movieFileBytes()
        let control = CompletionWorkflowControl()
        let authority = {
            MovieNightPlanningAuthority(movies: f.movies, users: f.users, nights: f.nights,
                authorization: { _ in control.currentAuthorization() }, verify: { _ in try await control.verify() })
        }
        let create = try MovieNightPollCommand.createDatePoll(groupID: f.event.groupId, creatorID: f.member.id,
            title: "Nur Planung", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        let createResult = await f.nights.performPoll(create, authority: authority(), now: PollTestSupport.now)
        #expect(createResult == .acceptedPendingSync(create.id))
        let poll = try #require(f.nights.pollsByGroup[f.event.groupId]?.first)
        let option = try poll.dateContent().options[0]
        let answer = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
            answers: [.init(optionID: option.id, decision: .maybe)], now: PollTestSupport.now)
        let answerResult = await f.nights.performPoll(answer, authority: authority(), now: PollTestSupport.now)
        #expect(answerResult == .acceptedPendingSync(answer.id))
        let edit = try MovieNightPollCommand.updateInformation(baseline: poll, title: "Nur Planung ergänzt",
            note: "Keine Sichtung", now: PollTestSupport.now)
        let editResult = await f.nights.performPoll(edit, authority: authority(), now: PollTestSupport.now)
        #expect(editResult == .acceptedPendingSync(edit.id))
        let current = try #require(f.nights.pollsByGroup[f.event.groupId]?.first)
        let cancel = try MovieNightPollCommand.cancel(baseline: current, now: PollTestSupport.now)
        let cancelResult = await f.nights.performPoll(cancel, authority: authority(), now: PollTestSupport.now)
        #expect(cancelResult == .acceptedPendingSync(cancel.id))
        #expect(f.movies.movies == watched)
        #expect(f.movies.backlogMovies == backlog)
        let unknownDateRemains = f.movies.movies.contains { $0.watchedDate == nil }
        #expect(unknownDateRemains)
        #expect(f.nights.eventsByGroup[f.event.groupId] == nightHistory)
        let persistedNights = try await f.local.loadConfirmed()
        #expect(persistedNights.eventsByGroup[f.event.groupId] == nightHistory)
        #expect(try f.movieFileBytes() == files)
        try await protected.verify(f)
        await f.cleanup()
    }
}
