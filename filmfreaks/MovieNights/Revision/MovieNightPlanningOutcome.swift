import Foundation

nonisolated enum MovieNightPlanningError: Error, LocalizedError, Equatable {
    case conflict, permissionDenied, invalidContext, unreadable, storage, completionInProgress

    var errorDescription: String? {
        switch self {
        case .conflict: return "Der Filmabend wurde inzwischen geändert. Bitte prüfe den aktuellen Termin und bestätige erneut."
        case .permissionDenied: return "Für diese Änderung besteht keine bestätigte Schreibberechtigung."
        case .invalidContext: return "Gruppe oder Profil ist nicht mehr aktuell. Bitte öffne die Aktion erneut."
        case .unreadable: return "Die Planungsdaten sind nicht lesbar oder stammen aus einer neueren Appversion. Sie bleiben erhalten."
        case .storage: return "Die Änderung konnte nicht dauerhaft bestätigt werden. Bitte erneut versuchen."
        case .completionInProgress: return "Für diesen Filmabend läuft bereits ein Abschluss. Bitte prüfe dessen aktuellen Stand."
        }
    }
}

nonisolated enum MovieNightPlanningOutcome: Equatable, Sendable {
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
        case .permissionDenied: return MovieNightPlanningError.permissionDenied.localizedDescription
        case .invalidContext: return MovieNightPlanningError.invalidContext.localizedDescription
        }
    }
}
