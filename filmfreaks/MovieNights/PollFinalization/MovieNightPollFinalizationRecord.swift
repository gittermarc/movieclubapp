import Foundation

/// A recovery receipt in the existing domain snapshot, never a second outbox.
nonisolated struct MovieNightPollFinalizationRecord: Codable, Equatable, Sendable {
    enum Phase: Int, Codable, Comparable, Sendable {
        case intent, claimed, eventCommitted, resolved
        static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    var schemaVersion = 1
    let plan: MovieNightPollFinalizationPlan
    let activationID: UUID
    let profileActivationID: UUID
    var phase: Phase
    var poll: MovieNightPoll?
    var cloudPending: Bool
    var targetRemoved = false
    var isRetired = false
    var pendingFilmApplication: MovieNightFilmPollApplication? = nil

    var id: UUID { plan.operationID }
    var groupID: String { plan.groupID }
    var pollID: UUID { plan.pollID }

    func validate() throws {
        try plan.validate()
        guard schemaVersion == 1 else { throw MovieNightPollError.unreadable }
        guard !isRetired || phase == .intent else { throw MovieNightPollError.unreadable }
        if let pendingFilmApplication {
            guard plan.isFilm, phase == .claimed, !targetRemoved, !isRetired else { throw MovieNightPollError.unreadable }
            try pendingFilmApplication.validate(plan: plan)
        }
        if phase == .intent {
            guard poll == nil, !cloudPending, !targetRemoved else { throw MovieNightPollError.unreadable }
        } else {
            guard let poll, try poll.finalizationPlan() == plan else { throw MovieNightPollError.unreadable }
            if phase == .resolved {
                guard try poll.status() == .resolved else { throw MovieNightPollError.unreadable }
            } else {
                let status = try poll.status()
                guard status == .claimed || status == .resolved else { throw MovieNightPollError.unreadable }
            }
        }
    }
}
