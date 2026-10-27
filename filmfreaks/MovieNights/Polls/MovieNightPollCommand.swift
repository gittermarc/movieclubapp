import Foundation

nonisolated enum MovieNightPollMutation: Codable, Equatable, Sendable {
    case create(MovieNightPoll)
    case update(baseline: MovieNightPoll, replacement: MovieNightPoll)
    case ballot(poll: MovieNightPoll, baseline: MovieNightPollBallot?, replacement: MovieNightPollBallot)
}

nonisolated struct MovieNightPollChange: Equatable, Sendable {
    let poll: MovieNightPoll?
    let ballot: MovieNightPollBallot?
    var isUnchanged: Bool { poll == nil && ballot == nil }
}

/// Captures the actual displayed baseline before authorization or IO. A ballot
/// replaces the entire own set and uses a fresh operation UUID as its revision.
nonisolated struct MovieNightPollCommand: Codable, Equatable, Sendable {
    var schemaVersion = 1
    let id: UUID
    let mutation: MovieNightPollMutation

    init(schemaVersion: Int = 1, id: UUID, mutation: MovieNightPollMutation) {
        self.schemaVersion = schemaVersion; self.id = id; self.mutation = mutation
    }

    var groupID: String {
        switch mutation {
        case .create(let poll), .update(let poll, _), .ballot(let poll, _, _): return poll.groupId
        }
    }

    var pollID: UUID {
        switch mutation {
        case .create(let poll), .update(let poll, _), .ballot(let poll, _, _): return poll.id
        }
    }

    var requestedAt: Date {
        switch mutation {
        case .create(let poll), .update(_, let poll): return poll.updatedAt
        case .ballot(_, _, let ballot): return ballot.updatedAt
        }
    }

    var memberID: UUID? {
        guard case .ballot(_, _, let ballot) = mutation else { return nil }
        return ballot.memberID
    }

    func validate(actorID: UUID, now: Date) throws {
        guard schemaVersion == 1, !groupID.isEmpty, now.timeIntervalSince1970.isFinite else {
            throw MovieNightPollError.unreadable
        }
        switch mutation {
        case .create(let poll):
            try poll.validate()
            guard poll.creatorID == actorID else { throw MovieNightPollError.permissionDenied }
            guard poll.revision == id, poll.createdAt == poll.updatedAt,
                  try poll.status() == .open else { throw MovieNightPollError.unreadable }
            switch try poll.kind() {
            case .date: try poll.dateContent().validatePublication(at: now)
            case .film: _ = try poll.filmContent()
            }
        case .update(let baseline, let replacement):
            try baseline.validate(); try replacement.validate()
            guard baseline.creatorID == actorID else { throw MovieNightPollError.permissionDenied }
            let replacementStatus = try replacement.status()
            guard replacementStatus == .open || replacementStatus == .cancelled else {
                throw MovieNightPollError.conflict
            }
            guard try baseline.status() == .open,
                  baseline.id == replacement.id, baseline.groupId == replacement.groupId,
                  baseline.creatorID == replacement.creatorID, baseline.createdAt == replacement.createdAt,
                  baseline.resultEventID == replacement.resultEventID, baseline.payload == replacement.payload,
                  baseline.schemaVersion == replacement.schemaVersion,
                  replacement.revision == id else { throw MovieNightPollError.conflict }
        case .ballot(let poll, let baseline, let replacement):
            try poll.validate()
            guard try poll.status() == .open else { throw MovieNightPollError.conflict }
            guard replacement.memberID == actorID else { throw MovieNightPollError.permissionDenied }
            guard replacement.revision == id else { throw MovieNightPollError.unreadable }
            try replacement.validate(for: poll)
            if let baseline {
                guard baseline.memberID == actorID else { throw MovieNightPollError.permissionDenied }
                try baseline.validate(for: poll)
            }
        }
    }

    func apply(currentPoll: MovieNightPoll?, currentBallot: MovieNightPollBallot?,
               actorID: UUID, now: Date) throws -> MovieNightPollChange {
        try validate(actorID: actorID, now: now)
        switch mutation {
        case .create(let poll):
            guard currentPoll == nil else { throw MovieNightPollError.conflict }
            return .init(poll: poll, ballot: nil)
        case .update(let baseline, let replacement):
            guard currentPoll == baseline else { throw MovieNightPollError.conflict }
            if baseline.title == replacement.title, baseline.note == replacement.note,
               baseline.statusPayload == replacement.statusPayload { return .init(poll: nil, ballot: nil) }
            return .init(poll: replacement, ballot: nil)
        case .ballot(let poll, let baseline, let replacement):
            guard let currentPoll, try currentPoll.acceptsBallotBaseline(poll),
                  currentBallot == baseline else { throw MovieNightPollError.conflict }
            if let baseline {
                if try replacement.hasEquivalentAnswers(to: baseline, for: currentPoll) {
                    return .init(poll: nil, ballot: nil)
                }
            }
            return .init(poll: nil, ballot: replacement)
        }
    }

}

nonisolated extension MovieNightPoll {
    /// Informational edits do not invalidate an already displayed ballot.
    /// Cancellation, identity or immutable-content differences always do.
    func acceptsBallotBaseline(_ baseline: MovieNightPoll) throws -> Bool {
        try validate(); try baseline.validate()
        return try status() == .open && baseline.status() == .open && id == baseline.id &&
            groupId == baseline.groupId && creatorID == baseline.creatorID &&
            createdAt == baseline.createdAt && resultEventID == baseline.resultEventID && payload == baseline.payload
    }
}
