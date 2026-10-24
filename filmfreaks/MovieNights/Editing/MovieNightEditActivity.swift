import Foundation

/// Additive, versioned detail on the existing statusChanged activity kind.
/// Old readers keep their generic activity; unknown payloads remain opaque.
nonisolated struct MovieNightEditActivity: Codable, Hashable, Sendable {
    static let cloudKey = "editPayload"
    static let keys: Set<String> = ["schemaVersion", "eventID", "groupID", "previousStartMilliseconds",
        "newStartMilliseconds", "changedMovie", "changedNote"]
    let schemaVersion: Int
    let eventID: UUID
    let groupID: String
    let previousStartMilliseconds: Int64?
    let newStartMilliseconds: Int64
    let changedMovie: Bool
    let changedNote: Bool

    init(change: MovieNightEventChange, result: MovieNightEvent) throws {
        schemaVersion = 1
        eventID = result.id
        groupID = result.groupId
        let previous = try MovieNightTermIdentity.milliseconds(change.baseline.proposedStart)
        let next = try MovieNightTermIdentity.milliseconds(result.proposedStart)
        newStartMilliseconds = next
        previousStartMilliseconds = previous == next ? nil : previous
        changedMovie = change.baseline.suggestedMovie != result.suggestedMovie
        changedNote = change.baseline.note != result.note
    }

    func validate(activity: MovieNightActivityEvent) throws {
        guard schemaVersion == 1, groupID == activity.groupId, eventID == activity.eventId,
              newStartMilliseconds == (try MovieNightTermIdentity.milliseconds(activity.eventStart)),
              previousStartMilliseconds != newStartMilliseconds,
              previousStartMilliseconds != nil || changedMovie || changedNote else { throw MovieNightPlanningError.unreadable }
    }

    var verb: String {
        if previousStartMilliseconds != nil { return "hat den Filmabend verschoben" }
        if changedMovie && changedNote { return "hat Film und Notiz geändert" }
        if changedMovie { return "hat den vorgeschlagenen Film geändert" }
        return "hat die Notiz geändert"
    }
}
