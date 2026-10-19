import Foundation

/// Local section search. It never loads providers, performs a refresh or runs an action.
nonisolated enum SettingsSearchSection: String, CaseIterable, Hashable, Sendable {
    case sync
    case groups
    case recovery
    case display
    case streaming
    case cache
    case info
    case about

    private var keywords: String {
        switch self {
        case .sync:
            return "iCloud Sync Synchronisierung synchronisieren Status Fehler ausstehende Änderungen zuletzt offline"
        case .groups:
            return "iCloud Gruppen Gruppenprüfung Gruppenerkennung Zugriff Freigabe geteilt Fehler Verbindung"
        case .recovery:
            return "Sammlung wiederherstellen Wiederherstellung Filme Bewertungen iCloud Bestand reparieren"
        case .display:
            return "Darstellung Aussehen Farben Farbschema Akzentfarbe hell dunkel Dark Mode System Schrift Schriftstil Typografie Layout Dichte Karten Listen Poster Grid Presets Bewertung anzeigen"
        case .streaming:
            return "Streaming Land Länder Region Anbieter bevorzugte Anbieter Favoriten Dienste Abos Abonnements"
        case .cache:
            return "Cache Speicher Speicherplatz Größe löschen Bilder Filmcover TMDb Metadaten lokal"
        case .info:
            return "Info Version Build TMDb Attribution Datenschutz"
        case .about:
            return "Über The Movie Club Hilfe Anleitung FAQ Fragen Filmtagebuch"
        }
    }

    static func matching(_ query: String) -> [SettingsSearchSection] {
        let tokens = normalized(query).split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
        guard !tokens.isEmpty else { return allCases }
        return allCases.filter { section in
            let haystack = normalized(section.keywords)
            return tokens.allSatisfy { haystack.contains($0) }
        }
    }

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive],
                     locale: Locale(identifier: "de_DE"))
    }
}
