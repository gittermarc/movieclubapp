import Foundation

/// Schema 2 shares the existing opaque editPayload field. Schema 1 editing
/// activities and unknown future payloads keep their original bytes.
nonisolated struct MovieNightSchedulingActivity: Codable, Hashable, Sendable {
    enum Action: String, Codable, Sendable { case established, released }

    static let keys: Set<String> = ["schemaVersion", "eventID", "groupID", "operationID", "term", "action"]
    let schemaVersion: Int
    let eventID: UUID
    let groupID: String
    let operationID: UUID
    let term: MovieNightTermIdentity
    let action: Action

    init(change: MovieNightEventChange, result: MovieNightEvent) throws {
        schemaVersion = 2
        eventID = result.id
        groupID = result.groupId
        operationID = change.operationID
        term = try result.termIdentity()
        switch change.scheduling {
        case .establish?: action = .established
        case .release?: action = .released
        case nil: throw MovieNightPlanningError.unreadable
        }
    }

    func validate(activity: MovieNightActivityEvent) throws {
        guard schemaVersion == 2, eventID == activity.eventId, groupID == activity.groupId,
              operationID == activity.id,
              term.startMilliseconds == (try MovieNightTermIdentity.milliseconds(activity.eventStart)) else {
            throw MovieNightPlanningError.unreadable
        }
        try term.validate(groupID: groupID, eventID: eventID)
    }

    var verb: String {
        switch action {
        case .established: return "hat den Termin festgelegt"
        case .released: return "hat die ausdrückliche Festlegung aufgehoben"
        }
    }

    func summary(status: MovieNightEvent.Status?) -> String {
        switch action {
        case .established:
            return "Die Teilnahmeantworten bleiben bestehen. Niemandem wird stellvertretend zugesagt."
        case .released:
            if status == .scheduled {
                return "Die Teilnahmeantworten bleiben bestehen. Durch die einstimmigen Zusagen ist der Abend weiterhin automatisch geplant."
            }
            return "Der Abend ist wieder ein Vorschlag. Die Teilnahmeantworten bleiben bestehen; einstimmige Zusagen planen ihn weiterhin automatisch."
        }
    }
}
