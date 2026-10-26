import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollCloudTests {
    @Test func differentMembersUseTheExistingBallotTypeAndIndependentCloudRows() async throws {
        let event = CompletionTestData.event()
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        let access = PollCloudRecordAccess()
        try FilmPollTestSupport.install(event, in: access)
        try access.install(poll)
        let writer = MovieNightPollCloudWriter(access: access)
        let options = try poll.filmContent().options
        let first = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: options.map(\.id), now: PollTestSupport.now)
        let second = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: UUID(), favoriteOptionIDs: [], now: PollTestSupport.now)
        let firstRecord = try FilmPollTestSupport.record(first, actor: event.proposerUserId)
        let secondMember = try #require(second.memberID)
        let secondRecord = try FilmPollTestSupport.record(second, actor: secondMember)
        access.beforeSave = { _ in
            try await writer.save([secondRecord], zoneID: nil, parent: nil, isCurrent: { true })
        }
        try await writer.save([firstRecord], zoneID: nil, parent: nil, isCurrent: { true })
        let firstRead = try access.ballot(poll, member: event.proposerUserId)
        let secondRead = try access.ballot(poll, member: secondMember)
        #expect(firstRead == firstRecord.ballot)
        #expect(secondRead == secondRecord.ballot)
        #expect(access.saveCount == 2)
        let ballotRecords = access.records.values.filter { $0.recordType == "MovieNightPollBallot" }
        #expect(ballotRecords.count == 2)
        let eventRecord = try #require(access.records[CKRecord.ID(recordName: event.id.uuidString)])
        let unchangedEvent = try MovieNightPlanningRecordCodec.event(eventRecord, groupID: event.groupId)
        #expect(unchangedEvent == event)
    }

    @Test func ownDeviceRaceRequiresReviewAndWithdrawalRejectsDelayedOldUpload() async throws {
        let event = CompletionTestData.event()
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        let access = PollCloudRecordAccess()
        try FilmPollTestSupport.install(event, in: access)
        try access.install(poll)
        let writer = MovieNightPollCloudWriter(access: access)
        let options = try poll.filmContent().options
        let initial = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
        let initialRecord = try FilmPollTestSupport.record(initial, actor: event.proposerUserId)
        let initialBallot = try #require(initialRecord.ballot)
        try await writer.save([initialRecord], zoneID: nil, parent: nil, isCurrent: { true })
        let first = try MovieNightPollCommand.approveFilms(poll: poll, baseline: initialBallot,
            memberID: event.proposerUserId, favoriteOptionIDs: [options[1].id], now: PollTestSupport.now)
        let withdraw = try MovieNightPollCommand.withdrawFilmFavorites(poll: poll, baseline: initialBallot,
            memberID: event.proposerUserId, now: PollTestSupport.now)
        let firstRecord = try FilmPollTestSupport.record(first, actor: event.proposerUserId)
        let withdrawRecord = try FilmPollTestSupport.record(withdraw, actor: event.proposerUserId)
        access.beforeSave = { _ in
            try await writer.save([withdrawRecord], zoneID: nil, parent: nil, isCurrent: { true })
        }
        await #expect(throws: MovieNightPollError.conflict) {
            try await writer.save([firstRecord], zoneID: nil, parent: nil, isCurrent: { true })
        }
        try await writer.save([initialRecord, withdrawRecord], zoneID: nil, parent: nil, isCurrent: { true })
        await #expect(throws: MovieNightPollError.conflict) {
            try await writer.save([initialRecord], zoneID: nil, parent: nil, isCurrent: { true })
        }
        let actual = try access.ballot(poll, member: event.proposerUserId)
        #expect(actual == withdrawRecord.ballot)
        #expect(access.saveCount == 2)
    }

    @Test(arguments: [false, true])
    func eventBecomingTerminalDuringBallotReadPreventsTheCloudWrite(completed: Bool) async throws {
        let event = CompletionTestData.event()
        let create = try FilmPollTestSupport.command(event: event,
            movies: FilmPollTestSupport.movies(groupID: event.groupId))
        let poll = try FilmPollTestSupport.poll(create)
        let access = PollCloudRecordAccess()
        var terminal = event
        if completed { terminal = try CompletionTestData.completed(event) }
        else { terminal.status = .cancelled }
        try FilmPollTestSupport.install(terminal, in: access)
        let eventID = CKRecord.ID(recordName: event.id.uuidString)
        let terminalRecord = try #require(access.records[eventID])
        try FilmPollTestSupport.install(event, in: access)
        try access.install(poll)
        let option = try poll.filmContent().options[0]
        let command = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: event.proposerUserId, favoriteOptionIDs: [option.id], now: PollTestSupport.now)
        let record = try FilmPollTestSupport.record(command, actor: event.proposerUserId)
        let ballotID = CKRecord.ID(recordName: MovieNightPollIdentity.ballotRecordName(
            groupID: event.groupId, pollID: poll.id, memberID: event.proposerUserId))
        func observe(_ fetchedID: CKRecord.ID) {
            if fetchedID == ballotID {
                access.records[eventID] = terminalRecord
                access.revisions[eventID, default: 0] += 1
            } else { access.afterFetch = observe }
        }
        access.afterFetch = observe
        await #expect(throws: MovieNightPollError.conflict) {
            try await MovieNightPollCloudWriter(access: access).save([record],
                zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.records[ballotID] == nil)
        #expect(access.saveCount == 0)
        let eventRecord = try #require(access.records[eventID])
        let actual = try MovieNightPlanningRecordCodec.event(eventRecord, groupID: event.groupId)
        #expect(actual == terminal)
    }
}
