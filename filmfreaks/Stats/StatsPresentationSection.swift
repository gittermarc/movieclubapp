import Foundation

/// Neutral, window-local disclosure choices; never persisted as statistics settings.
nonisolated enum StatsPresentationSection: String, CaseIterable, Identifiable, Hashable, Sendable {
    case taste
    case filmYear
    case members

    var id: Self { self }

    var title: String {
        switch self {
        case .taste: return "Unser Geschmack"
        case .filmYear: return "Filmjahr & Entdeckungen"
        case .members: return "Mitglieder & Vorschläge"
        }
    }

    var preview: String {
        switch self {
        case .taste:
            return "Was euch gefällt, wo ihr euch einig seid und wie ihr im Vergleich zu TMDb bewertet."
        case .filmYear:
            return "Eure Filmabende im Verlauf – mit Highlights, Genres, Darstellern und Orten."
        case .members:
            return "Wer mitbewertet, wer Filme vorschlägt und welche Vorschläge gut ankommen."
        }
    }

    var systemImage: String {
        switch self {
        case .taste: return "person.2.wave.2"
        case .filmYear: return "film.stack"
        case .members: return "person.3"
        }
    }

    static func required(for destination: AppStatisticsDestination) -> Self? {
        destination == .tasteDynamics ? .taste : nil
    }
}
