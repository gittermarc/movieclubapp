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
            let state = try MovieNightPlanningState.value(payload)
            try state.term.validate(groupID: groupID, eventID: eventID)
            revision = state.term.revisionID
        }
        return try Self(groupID: groupID, eventID: eventID, revisionID: revision, start: start)
    }
}

nonisolated struct MovieNightPlanningState: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let term: MovieNightTermIdentity
    let operationID: UUID
    let movieRevisionID: UUID?
    let filmSelectionOperations: [UUID]?

    init(term: MovieNightTermIdentity, operationID: UUID) {
        schemaVersion = 1
        self.term = term
        self.operationID = operationID
        movieRevisionID = nil
        filmSelectionOperations = nil
    }

    init(term: MovieNightTermIdentity, operationID: UUID, movieRevisionID: UUID?, filmSelectionOperations: [UUID]) {
        schemaVersion = 2
        self.term = term
        self.operationID = operationID
        self.movieRevisionID = movieRevisionID
        self.filmSelectionOperations = filmSelectionOperations
    }

    static let keys: Set<String> = ["schemaVersion", "term", "operationID", "movieRevisionID", "filmSelectionOperations"]
    var effectiveMovieRevisionID: UUID? { schemaVersion == 1 ? operationID : movieRevisionID }

    static func value(_ payload: MovieNightPlanningPayload) throws -> Self {
        guard let text = payload.cloudString, let data = text.data(using: .utf8),
              let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let version = object["schemaVersion"] as? Int, version == 1 || version == 2 else {
            throw MovieNightPlanningError.unreadable
        }
        let value = try payload.decode(Self.self, keys: keys, expectedVersion: version)
        if version == 1 {
            guard Set(object.keys).isSubset(of: ["schemaVersion", "term", "operationID"]),
                  value.movieRevisionID == nil, value.filmSelectionOperations == nil else { throw MovieNightPlanningError.unreadable }
        } else {
            guard let operations = value.filmSelectionOperations,
                  Set(operations).count == operations.count else { throw MovieNightPlanningError.unreadable }
        }
        return value
    }
}

nonisolated extension MovieNightEvent {
    func planningState() throws -> MovieNightPlanningState? {
        guard let planningPayload else { return nil }
        let value = try MovieNightPlanningState.value(planningPayload)
        try value.term.validate(groupID: groupId, eventID: id)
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
