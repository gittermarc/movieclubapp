import Foundation

/// Display values only. A saved routing context never implies current cloud access.
struct GroupDiscoveryPresentation {
    let title: String
    let systemImage: String
    let detail: String
    let scopeDetails: [String]
    let problems: [String]
    let isLoading: Bool

    init(result: GroupDiscoveryResult) {
        isLoading = result.phase == .loading
        switch result.phase {
        case .notLoaded:
            title = "Gruppen noch nicht geprüft"
            systemImage = "icloud"
            detail = "Die iCloud-Gruppen wurden in diesem App-Lauf noch nicht geladen. Gespeicherte Gruppen sind nur zuletzt bekannte Kontexte."
        case .loading:
            title = "Gruppen werden geprüft"
            systemImage = "arrow.triangle.2.circlepath"
            detail = "Vorhandene Gruppen bleiben sichtbar, während der aktuelle Zugriff geprüft wird."
        case .loaded:
            title = "Gruppen geprüft"
            systemImage = "checkmark.icloud"
            detail = result.isConfirmedEmpty
                ? "Der vollständige Abruf hat keine verfügbaren Cloud-Gruppen gefunden."
                : "Der Abruf der eigenen und geteilten Gruppen ist abgeschlossen."
        case .partial:
            title = "Gruppen teilweise geprüft"
            systemImage = "exclamationmark.icloud"
            detail = "Erfolgreich geladene Gruppen bleiben nutzbar. Bei den übrigen Gruppen ist der aktuelle Zugriff noch nicht vollständig bestätigt."
        case .failed:
            title = "Gruppenprüfung fehlgeschlagen"
            systemImage = "exclamationmark.icloud"
            detail = "Gespeicherte Gruppen und die aktuelle Auswahl bleiben erhalten. Ein fehlgeschlagener Abruf bedeutet nicht, dass du keine Gruppe hast."
        }
        scopeDetails = [Self.scopeDescription(result.owned), Self.scopeDescription(result.shared)]
        var messages = result.problems.map(\.message)
        for entry in result.entries {
            if let problem = entry.problem, !messages.contains(problem.message) {
                messages.append("\(entry.context.name): \(problem.message)")
            }
        }
        var seen = Set<String>()
        problems = messages.filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    static func badge(for entry: GroupDiscoveryEntry) -> String {
        switch entry.availability {
        case .verified: return GroupSettingsPresentation.groupKindText(for: entry.context)
        case .lastKnown: return "Zuletzt bekannt"
        case .unavailable: return "Nicht verfügbar"
        }
    }

    static func detail(for entry: GroupDiscoveryEntry) -> String {
        switch entry.availability {
        case .verified:
            return GroupSettingsPresentation.groupDetailText(for: entry.context)
        case .lastKnown:
            let detail = "Gespeicherter Gruppenkontext. Der aktuelle Zugriff ist noch nicht bestätigt; Cloud-Aktionen bleiben bis zur erfolgreichen Prüfung gesperrt."
            if let problem = entry.problem { return "\(detail) \(problem.message)" }
            return detail
        case .unavailable:
            return entry.problem?.message ?? "Diese Gruppe ist derzeit nicht mehr zugänglich. Cloud-Aktionen sind gesperrt."
        }
    }

    private static func scopeDescription(_ scope: GroupDiscoveryScopeResult) -> String {
        let name = scope.scope == .private ? "Eigene Gruppen" : "Geteilte Gruppen"
        let verifiedCount = scope.entries.filter { entry in
            if case .verified = entry.availability { return true }
            return false
        }.count
        if scope.isComplete {
            return "\(name): Abruf abgeschlossen, \(verifiedCount) bestätigt."
        }
        return "\(name): noch nicht vollständig geprüft, \(verifiedCount) bestätigt."
    }
}
