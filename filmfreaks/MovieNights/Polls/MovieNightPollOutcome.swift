import Foundation

nonisolated enum MovieNightPollOutcome: Equatable, Sendable {
    case unchanged
    case acceptedPendingSync(UUID)
    case confirmed(UUID)
    case conflict(String)
    case permissionDenied
    case invalidContext
    case storageFailure(String)

    var message: String {
        switch self {
        case .unchanged: return "Keine Änderung."
        case .acceptedPendingSync: return "Lokal gespeichert – Synchronisierung ausstehend."
        case .confirmed: return "Gespeichert."
        case .conflict(let message), .storageFailure(let message): return message
        case .permissionDenied: return MovieNightPollError.permissionDenied.localizedDescription
        case .invalidContext: return MovieNightPollError.invalidContext.localizedDescription
        }
    }
}
