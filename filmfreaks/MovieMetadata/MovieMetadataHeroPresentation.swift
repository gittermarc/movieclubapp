import Foundation

/// Read-only presentation keeps missing metadata and unassigned TMDb scores out
/// of the hero without changing any persisted movie data.
nonisolated struct MovieMetadataHeroPresentation: Equatable, Sendable {
    nonisolated struct Rating: Equatable, Identifiable, Sendable {
        let source: String
        let value: Double
        let systemImage: String

        var id: String { source }
        var text: String { "\(source) \(String(format: "%.1f", value))" }
        var accessibilityText: String { "\(source)-Bewertung, \(String(format: "%.1f", value)) von 10" }
    }

    let title: String
    let year: String?
    let ratings: [Rating]
    let metadata: [String]

    init(title: String, year: String?, tmdbRating: Double?, groupRating: Double?, runtime: String?, certification: String?) {
        self.title = Self.nonempty(title) ?? "Unbekannter Titel"
        self.year = Self.nonempty(year)
        self.ratings = [
            Self.rating(value: tmdbRating, source: "TMDb", symbol: "star.fill"),
            Self.rating(value: groupRating, source: "Gruppe", symbol: "person.3.fill")
        ].compactMap { $0 }
        self.metadata = [Self.nonempty(runtime), Self.nonempty(certification)].compactMap { $0 }
    }

    private static func nonempty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    private static func rating(value: Double?, source: String, symbol: String) -> Rating? {
        guard let value, value.isFinite, value > 0 else { return nil }
        return Rating(source: source, value: value, systemImage: symbol)
    }
}
