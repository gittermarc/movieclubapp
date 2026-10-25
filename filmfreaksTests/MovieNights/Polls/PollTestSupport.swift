import Foundation
@testable import filmfreaks

nonisolated enum PollTestSupport {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let creator = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    static let member = UUID(uuidString: "00000000-0000-4000-8000-000000000002")!

    static func poll(groupID: String = "poll-club", id: UUID = UUID(),
                     creatorID: UUID = creator) throws -> MovieNightPoll {
        let command = try MovieNightPollCommand.createDatePoll(groupID: groupID, creatorID: creatorID,
            title: "Unser nächster Filmabend", options: [
                .init(utcMinute: 30_000_060), .init(utcMinute: 30_001_500)
            ], planningTimeZoneID: "Europe/Berlin", pollID: id, now: now)
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        return poll
    }

    static func ballot(poll: MovieNightPoll, memberID: UUID, decision: MovieNightPollDecision = .yes,
                       baseline: MovieNightPollBallot? = nil, operationID: UUID = UUID()) throws -> MovieNightPollBallot {
        let option = try poll.dateContent().options[0]
        let command = try MovieNightPollCommand.answer(poll: poll, baseline: baseline, memberID: memberID,
            answers: [.init(optionID: option.id, decision: decision)], operationID: operationID, now: now)
        guard case .ballot(_, _, let ballot) = command.mutation else { throw MovieNightPollError.unreadable }
        return ballot
    }
}
