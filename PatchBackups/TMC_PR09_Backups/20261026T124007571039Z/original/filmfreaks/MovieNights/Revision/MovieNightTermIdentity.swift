import Foundation

/// Milliseconds are the canonical instant on JSON and CKRecord boundaries.
/// A missing revision denotes a legacy event, never a local revision counter.
nonisolated struct MovieNightTermIdentity: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let groupID: String
    let eventID: UUID
    let revisionID: UUID?
    let startMilliseconds: Int64

    init(groupID: String, eventID: UUID, revisionID: UUID?, start: Date) throws {
        schemaVersion = 1
        self.groupID = groupID
        self.eventID = eventID
        self.revisionID = revisionID
        startMilliseconds = try Self.milliseconds(start)
    }

    static func milliseconds(_ date: Date) throws -> Int64 {
        let value = (date.timeIntervalSince1970 * 1_000).rounded()
        guard value.isFinite, value > Double(Int64.min), value < Double(Int64.max) else {
            throw MovieNightPlanningError.unreadable
        }
        return Int64(value)
    }

    var date: Date { Date(timeIntervalSince1970: Double(startMilliseconds) / 1_000) }

    func validate(groupID: String, eventID: UUID) throws {
        guard schemaVersion == 1, self.groupID == groupID, self.eventID == eventID,
              !groupID.isEmpty else { throw MovieNightPlanningError.unreadable }
    }

    static let keys: Set<String> = ["schemaVersion", "groupID", "eventID", "revisionID", "startMilliseconds"]

    static func resolve(groupID: String, eventID: UUID, start: Date,
                        payload: MovieNightPlanningPayload?) throws -> Self {
        var revision: UUID?
        if let payload {
            let state = try payload.decode(MovieNightPlanningState.self, keys: MovieNightPlanningState.keys)
            try state.term.validate(groupID: groupID, eventID: eventID)
            guard state.schemaVersion == 1 else { throw MovieNightPlanningError.unreadable }
            revision = state.term.revisionID
        }
        return try Self(groupID: groupID, eventID: eventID, revisionID: revision, start: start)
    }
}

nonisolated struct MovieNightPlanningState: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let term: MovieNightTermIdentity
    let operationID: UUID

    init(term: MovieNightTermIdentity, operationID: UUID) {
        schemaVersion = 1
        self.term = term
        self.operationID = operationID
    }

    static let keys: Set<String> = ["schemaVersion", "term", "operationID"]
}

extension MovieNightEvent {
    func planningState() throws -> MovieNightPlanningState? {
        guard let planningPayload else { return nil }
        let value = try planningPayload.decode(MovieNightPlanningState.self, keys: MovieNightPlanningState.keys)
        try value.term.validate(groupID: groupId, eventID: id)
        guard value.schemaVersion == 1 else { throw MovieNightPlanningError.unreadable }
        return value
    }

    /// The actual instant also participates when a very old client changes the
    /// start without updating the optional planning field.
    func termIdentity() throws -> MovieNightTermIdentity {
        try MovieNightTermIdentity.resolve(groupID: groupId, eventID: id, start: proposedStart, payload: planningPayload)
    }

    var planningIssue: String? {
        do { _ = try termIdentity(); return nil }
        catch { return MovieNightPlanningError.unreadable.localizedDescription }
    }
}
