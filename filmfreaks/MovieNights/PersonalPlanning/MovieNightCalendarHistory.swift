import Foundation

/// Personal receipts never become group events, cloud intentions or evidence
/// that a calendar entry still exists. Only the last reported save is retained.
nonisolated struct MovieNightCalendarHistoryKey: Codable, Hashable, Sendable {
    let groupID: String
    let memberID: UUID
    let eventID: UUID
}

nonisolated struct MovieNightCalendarHistoryRecord: Codable, Equatable, Sendable {
    let key: MovieNightCalendarHistoryKey
    let source: MovieNightCalendarSource
    let savedAt: Date

    func validate() throws {
        guard !key.groupID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              source.event.groupId == key.groupID, source.event.id == key.eventID,
              source.term == (try source.event.termIdentity()),
              savedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw MovieNightCalendarHistoryError.unreadable
        }
    }
}

nonisolated enum MovieNightCalendarHistoryError: LocalizedError, Equatable {
    case unreadable
    case verificationFailed
    case unavailable

    var errorDescription: String? {
        switch self {
        case .unreadable:
            return "Die persönliche Übernahmehistorie konnte nicht gelesen werden."
        case .verificationFailed:
            return "Die persönliche Übernahmehistorie konnte lokal nicht bestätigt werden."
        case .unavailable:
            return "Die persönliche Übernahmehistorie ist in diesem Betriebsmodus nicht verfügbar."
        }
    }
}
