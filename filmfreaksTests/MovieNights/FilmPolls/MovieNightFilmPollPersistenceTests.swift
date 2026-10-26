import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollPersistenceTests {
    @Test func bothKindsAndTheirIndependentBallotsRoundTripThroughTheActualSnapshot() async throws {
        let resources = DataSafetyResources(component: "film-poll-both-kinds")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await FilmPollTestSupport.seedEvent(event, in: local)
        let filmCreate = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(filmCreate)
        let datePoll = try PollTestSupport.poll(groupID: event.groupId)
        _ = try await FilmPollTestSupport.commit(filmCreate, actor: event.proposerUserId, to: local)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(datePoll), to: local)
        let options = try poll.filmContent().options
        let filmAnswer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: options.map(\.id), now: PollTestSupport.now)
        _ = try await FilmPollTestSupport.commit(filmAnswer, actor: event.proposerUserId, to: local)
        let dateBallot = try PollTestSupport.ballot(poll: datePoll, memberID: event.proposerUserId)
        _ = try await PollPersistenceTestSupport.commit(PollCloudTestData.vote(datePoll, replacement: dateBallot), to: local)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let saved = try await restarted.loadConfirmed()
        #expect(saved.schemaVersion == 5)
        #expect(saved.pollsByGroup[event.groupId] == [poll, datePoll])
        let filmBallotValue = saved.pollBallotsByGroup[event.groupId]?.first { $0.pollID == poll.id }
        let filmBallot = try #require(filmBallotValue)
        let filmPayload = try filmBallot.filmContent(for: poll)
        #expect(Set(filmPayload.favoriteOptionIDs) == Set(options.map(\.id)))
        #expect(throws: MovieNightPollError.unreadable) { _ = try filmBallot.dateContent(for: datePoll) }
        #expect(throws: MovieNightPollError.unreadable) { _ = try dateBallot.filmContent(for: poll) }
        #expect(saved.pollRecords.count == 4)
        #expect(saved.eventsByGroup[event.groupId] == [event])
        #expect(saved.presetsByGroup.isEmpty)
        #expect(saved.responsesByGroup.isEmpty)
    }

    @Test func submittedEmptyAndWithdrawalRemainDifferentAfterRestartAndOldReplay() async throws {
        let resources = DataSafetyResources(component: "film-poll-empty-withdrawal")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await FilmPollTestSupport.seedEvent(event, in: local)
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        _ = try await FilmPollTestSupport.commit(create, actor: event.proposerUserId, to: local)
        let empty = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: [], now: PollTestSupport.now)
        let emptyReceipt = try await FilmPollTestSupport.commit(empty, actor: event.proposerUserId, to: local)
        let emptyBallot = try #require(emptyReceipt.record?.ballot)
        let emptyPayload = try emptyBallot.filmContent(for: poll)
        #expect(emptyPayload.state == .submitted)
        #expect(emptyPayload.favoriteOptionIDs.isEmpty)
        let withdrawal = try MovieNightPollCommand.withdrawFilmFavorites(poll: poll, baseline: emptyBallot,
            memberID: event.proposerUserId, now: PollTestSupport.now)
        let withdrawalReceipt = try await FilmPollTestSupport.commit(withdrawal, actor: event.proposerUserId, to: local)
        let withdrawnBallot = try #require(withdrawalReceipt.record?.ballot)
        let withdrawnPayload = try withdrawnBallot.filmContent(for: poll)
        #expect(withdrawnPayload.state == .withdrawn)
        #expect(withdrawnPayload.favoriteOptionIDs.isEmpty)
        #expect(withdrawnBallot.revision != emptyBallot.revision)
        let restart = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let saved = try await restart.loadConfirmed()
        var echo = MovieNightPollCloudBatch()
        echo.ballots = [emptyBallot]
        var incoming = saved
        try MovieNightPollReadMerge.apply(echo, groupID: event.groupId, to: &incoming)
        _ = try await restart.commitPollRead(incoming, backfillKey: nil, permit: MovieNightCompletionPermit())
        let after = try await restart.loadConfirmed()
        #expect(after.pollBallotsByGroup[event.groupId] == [withdrawnBallot])
        let stale = try MovieNightPollCommand.approveFilms(poll: poll, baseline: emptyBallot,
            memberID: event.proposerUserId, favoriteOptionIDs: [], now: PollTestSupport.now)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await FilmPollTestSupport.commit(stale, actor: event.proposerUserId, to: restart)
        }
    }

    @Test func filmBallotJournalKeepsWholeCASChainAndOldAckCannotEraseWithdrawal() throws {
        let resources = DataSafetyResources(component: "film-poll-journal-ack")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let event = CompletionTestData.event()
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        let options = try poll.filmContent().options
        let first = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: [options[0].id, options[1].id], now: PollTestSupport.now)
        let firstRecord = try FilmPollTestSupport.record(first, actor: event.proposerUserId)
        let firstBallot = try #require(firstRecord.ballot)
        let old = try journal.recordPolls([firstRecord], token: UUID())
        let withdraw = try MovieNightPollCommand.withdrawFilmFavorites(poll: poll, baseline: firstBallot,
            memberID: event.proposerUserId, now: PollTestSupport.now)
        let withdrawRecord = try FilmPollTestSupport.record(withdraw, actor: event.proposerUserId)
        let latest = try journal.recordPolls([firstRecord, withdrawRecord], token: UUID())
        try journal.removeConfirmed(recordType: .pollBallot, recordId: old.recordId,
            matchingToken: old.token, groupId: event.groupId)
        let restored = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let entries = try restored.entriesConfirmed(groupId: event.groupId)
        #expect(entries.count == 1)
        #expect(entries.first?.token == latest.token)
        #expect(entries.first?.pollRecords == [firstRecord, withdrawRecord])
    }
}
