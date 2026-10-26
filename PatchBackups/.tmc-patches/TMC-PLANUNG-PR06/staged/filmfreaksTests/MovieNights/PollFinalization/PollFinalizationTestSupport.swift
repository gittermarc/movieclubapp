import Foundation
import Testing
@testable import filmfreaks

@MainActor
enum PollFinalizationTestSupport {
    static let now = PollTestSupport.now

    static func seed(_ fixture: CompletionWorkflowFixture, note: String? = nil) async throws -> MovieNightPoll {
        let command = try MovieNightPollCommand.createDatePoll(groupID: fixture.group,
            creatorID: fixture.member.id, title: "Gemeinsamer Filmabend", note: note,
            options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
            planningTimeZoneID: "Europe/Berlin", now: now)
        let outcome = await fixture.nights.performPoll(command,
            authority: fixture.planningAuthority(), now: now)
        #expect(outcome == .confirmed(command.id))
        return try #require(fixture.nights.pollsByGroup[fixture.group]?.first)
    }

    static func vote(_ fixture: CompletionWorkflowFixture, poll: MovieNightPoll,
                     optionID: UUID, decision: MovieNightPollDecision) async throws {
        let command = try MovieNightPollCommand.answer(poll: poll, baseline: nil,
            memberID: fixture.member.id, answers: [.init(optionID: optionID, decision: decision)], now: now)
        let result = await fixture.nights.performPoll(command,
            authority: fixture.planningAuthority(), now: now)
        #expect(result == .confirmed(command.id))
    }

    static func option(_ poll: MovieNightPoll, at index: Int = 0) throws -> MovieNightPollDateOption {
        let options = try poll.dateContent().options
        guard options.indices.contains(index) else { throw MovieNightPollError.unreadable }
        return options[index]
    }
}
