import Foundation

/// An explicit scheduling decision, independent of each member's attendance.
/// A released marker retains the operation that removed the fact so an older
/// fieldless snapshot cannot silently restore it.
nonisolated struct MovieNightSchedulingState: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable { case established, released }

    let schemaVersion: Int
    let kind: Kind
    let term: MovieNightTermIdentity
    let operationID: UUID
    let memberID: UUID
    let memberName: String
    let changedMilliseconds: Int64

    init(kind: Kind, term: MovieNightTermIdentity, operationID: UUID,
         memberID: UUID, memberName: String, changedAt: Date) throws {
        schemaVersion = 1
        self.kind = kind
        self.term = term
        self.operationID = operationID
        self.memberID = memberID
        self.memberName = memberName
        changedMilliseconds = try MovieNightTermIdentity.milliseconds(changedAt)
    }

    var changedAt: Date {
        Date(timeIntervalSince1970: Double(changedMilliseconds) / 1_000)
    }

    static let keys: Set<String> = ["schemaVersion", "kind", "term", "operationID",
        "memberID", "memberName", "changedMilliseconds"]
}

/// Part of the original event patch and its durable receipt. The automatic
/// release result is captured by the explicit action from effective answers.
nonisolated enum MovieNightSchedulingAction: Codable, Hashable, Sendable {
    case establish
    case release(automaticStatus: MovieNightEvent.Status)
}

nonisolated extension MovieNightEvent {
    func schedulingState() throws -> MovieNightSchedulingState? {
        guard let schedulingPayload else { return nil }
        let state = try schedulingPayload.decode(MovieNightSchedulingState.self,
            keys: MovieNightSchedulingState.keys)
        try state.term.validate(groupID: groupId, eventID: id)
        guard state.schemaVersion == 1, state.memberID == proposerUserId else {
            throw MovieNightPlanningError.unreadable
        }
        return state
    }

    /// A syntactically known fact for a different term is historical, never a
    /// confirmation of the event's actual current instant.
    var explicitScheduling: MovieNightSchedulingState? {
        guard let state = try? schedulingState(), state.kind == .established,
              state.term == (try? termIdentity()) else { return nil }
        return state
    }

    var hasExplicitScheduling: Bool { explicitScheduling != nil }

    var schedulingIssue: String? {
        do { _ = try schedulingState(); return nil }
        catch { return MovieNightPlanningError.unreadable.localizedDescription }
    }
}
