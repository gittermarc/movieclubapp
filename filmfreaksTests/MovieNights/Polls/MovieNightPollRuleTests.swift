import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollRuleTests {
    @Test func publicationValidatesNamedLimitsWithoutTruncation() throws {
        let options = [MovieNightPollDateOption(utcMinute: 30_000_060), .init(utcMinute: 30_000_061)]
        let command = try MovieNightPollCommand.createDatePoll(groupID: "A", creatorID: PollTestSupport.creator,
            title: String(repeating: "🧑🏽‍💻", count: MovieNightPollLimits.maximumTitleCharacters),
            note: String(repeating: "n", count: MovieNightPollLimits.maximumNoteCharacters), options: options,
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        guard case .create(let poll) = command.mutation else { Issue.record("Expected poll"); return }
        #expect(poll.title.count == 80)
        #expect(poll.note?.count == 1000)
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollCommand.createDatePoll(groupID: "A", creatorID: PollTestSupport.creator,
                title: String(repeating: "x", count: 81), options: options,
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        }
        #expect(throws: (any Error).self) { try MovieNightPoll.validateText(title: "  \n", note: nil) }
        #expect(throws: (any Error).self) { try MovieNightPoll.validateText(title: "A", note: String(repeating: "x", count: 1001)) }
    }

    @Test func invalidOptionsNeverBecomeAPublishedPoll() throws {
        let first = MovieNightPollDateOption(utcMinute: 30_000_060)
        let invalidSets = [[first], [first, .init(utcMinute: first.utcMinute)],
            [first, .init(id: first.id, utcMinute: first.utcMinute + 1)],
            (0..<13).map { MovieNightPollDateOption(utcMinute: first.utcMinute + Int64($0)) }]
        for options in invalidSets {
            #expect(throws: (any Error).self) {
                _ = try MovieNightPollCommand.createDatePoll(groupID: "A", creatorID: PollTestSupport.creator,
                    title: "Abend", options: options, planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            }
        }
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollDateOption(startDate: PollTestSupport.now.addingTimeInterval(1))
        }
        let poll = try PollTestSupport.poll()
        let content = try poll.dateContent()
        #expect(throws: (any Error).self) { try content.validatePublication(at: content.options[0].startDate) }
        let invalidZone = MovieNightDatePollContent(contentRevision: UUID(), planningTimeZoneID: "Not/AZone", options: content.options)
        #expect(throws: (any Error).self) { try invalidZone.validate() }
    }

    @Test func immutableOptionsMetadataAndTerminalCancellationHaveSeparateRules() throws {
        let poll = try PollTestSupport.poll()
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let information = try MovieNightPollCommand.updateInformation(baseline: poll, title: "Neuer Titel", note: "Treffpunkt", now: PollTestSupport.now)
        let informationChange = try information.apply(currentPoll: poll, currentBallot: nil,
            actorID: poll.creatorID, now: PollTestSupport.now)
        let edited = try #require(informationChange.poll)
        let ownChange = try MovieNightPollCommand.answer(poll: poll, baseline: ballot, memberID: ballot.memberID,
            answers: [], now: PollTestSupport.now)
        let accepted = try ownChange.apply(currentPoll: edited, currentBallot: ballot,
            actorID: ballot.memberID, now: PollTestSupport.now)
        #expect(accepted.ballot != nil)
        #expect(edited.payload == poll.payload)
        let cancel = try MovieNightPollCommand.cancel(baseline: edited, now: PollTestSupport.now)
        let cancellationChange = try cancel.apply(currentPoll: edited, currentBallot: nil,
            actorID: poll.creatorID, now: PollTestSupport.now)
        let cancelled = try #require(cancellationChange.poll)
        #expect(try cancelled.status() == .cancelled)
        #expect(throws: (any Error).self) { _ = try ownChange.apply(currentPoll: cancelled, currentBallot: ballot,
            actorID: ballot.memberID, now: PollTestSupport.now) }
        #expect(throws: (any Error).self) { _ = try MovieNightPollCommand.updateInformation(baseline: cancelled,
            title: "Wieder geöffnet", note: nil) }
        let content = try poll.dateContent()
        let changedContent = MovieNightDatePollContent(contentRevision: content.contentRevision,
            planningTimeZoneID: content.planningTimeZoneID,
            options: [.init(utcMinute: 30_000_061), .init(utcMinute: 30_001_501)])
        let forged = MovieNightPoll(id: poll.id, groupId: poll.groupId, creatorID: poll.creatorID, title: poll.title,
            note: poll.note, createdAt: poll.createdAt, updatedAt: poll.updatedAt,
            payload: try MovieNightPollPayload(changedContent), statusPayload: poll.statusPayload,
            resultEventID: poll.resultEventID, revision: UUID())
        let command = MovieNightPollCommand(id: forged.revision, mutation: .update(baseline: poll, replacement: forged))
        #expect(throws: (any Error).self) { try command.validate(actorID: poll.creatorID, now: PollTestSupport.now) }
    }

    @Test func utcMinutesKeepBothRepeatedLocalTimesAndExpiredHistory() throws {
        let first = Date(timeIntervalSince1970: 1_792_888_200)
        let second = first.addingTimeInterval(3600)
        let options = [try MovieNightPollDateOption(startDate: first), try MovieNightPollDateOption(startDate: second)]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let firstWall = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: first)
        let secondWall = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: second)
        #expect(firstWall == secondWall)
        #expect(calendar.timeZone.secondsFromGMT(for: first) != calendar.timeZone.secondsFromGMT(for: second))
        let content = MovieNightDatePollContent(contentRevision: UUID(), planningTimeZoneID: "Europe/Berlin", options: options)
        try content.validate()
        #expect(options[0].startDate == first)
        #expect(options[1].utcMinute - options[0].utcMinute == 60)
        let poll = try PollTestSupport.poll()
        let result = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [],
            currentMemberIDs: [PollTestSupport.creator], ownMemberID: nil)
        #expect(result.options.count == 2)
    }
}
