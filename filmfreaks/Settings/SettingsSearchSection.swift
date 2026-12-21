import Foundation

/// Local section search. It never loads providers, performs a refresh or runs an action.
nonisolated enum SettingsSearchSection: String, CaseIterable, Hashable, Sendable {
    case display
    case hiddenRecommendations
    case streaming
    case collectionExport
    case sync
    case groups
    case recovery
    case cache
    case info
    case about

    private var keywords: String {
        switch self {
        case .sync:
            return "iCloud Sync Syncdetails Synchronisierung synchronisieren Status Fehler ausstehende Änderungen zuletzt offline Sammlung Mitglieder Details"
        case .groups:
            return "iCloud Gruppen Gruppenprüfung Gruppenerkennung Gruppendiagnose Gruppen-ID Zugriff Freigabe geteilt Fehler Verbindung Details"
        case .recovery:
            return "Sammlung wiederherstellen Wiederherstellung Filme Bewertungen iCloud Bestand reparieren"
        case .display:
            return "Darstellung Aussehen Farben Farbschema Akzentfarbe hell dunkel Dark Mode System Schrift Schriftstil Typografie Layout Dichte Karten Listen Poster Grid Presets Bewertung Bewertungsmaßstab Durchschnitt Fazit anzeigen"
        case .hiddenRecommendations:
            return "Ausgeblendete Empfehlungen Vorschläge Für mich ausblenden wieder einblenden versteckt verborgen Für euch Für dich Abwechslung Mehr wie dieser Film"
        case .streaming:
            return "Streaming Land Länder Region Anbieter bevorzugte Anbieter Favoriten Dienste Abos Abonnements"
        case .collectionExport:
            return "Sammlung exportieren Export Bewertungen Datei Tabelle JSON CSV"
        case .cache:
            return "Cache Speicher Speicherplatz Größe löschen Bilder Filmcover TMDb Metadaten lokal"
        case .info:
            return "Info Version Build TMDb Attribution Datenschutz"
        case .about:
            return "Über The Movie Club Hilfe Anleitung FAQ Fragen Filmtagebuch"
        }
    }

    static func matching(_ query: String, includesExport: Bool = true) -> [SettingsSearchSection] {
        let tokens = searchTokens(query)
        return allCases.filter { section in
            guard includesExport || section != .collectionExport else { return false }
            guard !tokens.isEmpty else { return true }
            let haystack = normalized(section.keywords)
            return tokens.allSatisfy { haystack.contains($0) }
        }
    }

    static func isFiltering(_ query: String) -> Bool {
        !searchTokens(query).isEmpty
    }

    private static func searchTokens(_ query: String) -> [Substring] {
        normalized(query).split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
    }

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive],
                     locale: Locale(identifier: "de_DE"))
    }
}
