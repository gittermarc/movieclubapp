import Foundation

/// A successful result always means that the rating is durably stored locally.
/// Pending CloudKit work is an accepted save and may safely survive app termination.
nonisolated enum MovieRatingSaveResult: Equatable, Sendable {
    case saved
    case savedPendingSync
    case localFailure(message: String)
    case notAllowed(message: String)

    var isLocallyAccepted: Bool {
        switch self {
        case .saved, .savedPendingSync:
            return true
        case .localFailure, .notAllowed:
            return false
        }
    }

    var feedbackText: String {
        switch self {
        case .saved:
            return "Bewertung gespeichert"
        case .savedPendingSync:
            return "Bewertung gespeichert – Synchronisierung ausstehend"
        case .localFailure(let message):
            let detail = message.trimmingCharacters(in: .whitespacesAndNewlines)
            return detail.isEmpty
                ? "Bewertung konnte nicht gespeichert werden"
                : "Bewertung konnte nicht gespeichert werden – \(detail)"
        case .notAllowed(let message):
            return message
        }
    }
}
