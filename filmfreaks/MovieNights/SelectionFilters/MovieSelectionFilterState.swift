import Foundation

/// A transient choice owned by one planning presentation, never user defaults.
nonisolated struct MovieSelectionFilterState: Equatable, Sendable {
    var genreIDs: Set<Int> = []
    var maximumRuntimeMinutes: Int? = nil
    var includeUnknown = false
    var streaming = MovieSelectionStreamingFilter()

    var activeCount: Int { (genreIDs.isEmpty ? 0 : 1) + (maximumRuntimeMinutes == nil ? 0 : 1) + (streaming.enabled ? 1 : 0) }
    var isActive: Bool { activeCount > 0 }
    var validationMessage: String? { streaming.validationMessage }
    var summary: String {
        var parts: [String] = []
        if !genreIDs.isEmpty {
            parts.append(MovieSelectionGenre.catalog.filter { genreIDs.contains($0.id) }.map(\.name).joined(separator: " oder "))
        }
        if let maximumRuntimeMinutes { parts.append("Bis \(maximumRuntimeMinutes) Minuten") }
        if streaming.enabled { parts.append(streaming.summary) }
        if isActive && includeUnknown { parts.append("Ungeprüfte einbezogen") }
        return parts.isEmpty ? "Alle zulässigen Filme" : parts.joined(separator: " · ")
    }
}

nonisolated struct MovieSelectionFilterContext: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let memberID: UUID?
    let profileActivationID: UUID?

    init(context: MovieRatingWriteContext, memberID: UUID? = nil, profileActivationID: UUID? = nil) {
        self.context = context
        self.memberID = memberID
        self.profileActivationID = profileActivationID
    }
}

nonisolated struct MovieSelectionGenre: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let aliases: [String]

    static let catalog: [MovieSelectionGenre] = [
        .init(id: 28, name: "Action", aliases: ["action"]),
        .init(id: 12, name: "Abenteuer", aliases: ["abenteuer", "adventure"]),
        .init(id: 16, name: "Animation", aliases: ["animation"]),
        .init(id: 35, name: "Komödie", aliases: ["komödie", "comedy"]),
        .init(id: 80, name: "Krimi", aliases: ["krimi", "crime"]),
        .init(id: 99, name: "Dokumentarfilm", aliases: ["dokumentarfilm", "documentary"]),
        .init(id: 18, name: "Drama", aliases: ["drama"]),
        .init(id: 10751, name: "Familie", aliases: ["familie", "family"]),
        .init(id: 14, name: "Fantasy", aliases: ["fantasy"]),
        .init(id: 36, name: "Historie", aliases: ["historie", "history"]),
        .init(id: 27, name: "Horror", aliases: ["horror"]),
        .init(id: 10402, name: "Musik", aliases: ["musik", "music"]),
        .init(id: 9648, name: "Mystery", aliases: ["mystery"]),
        .init(id: 10749, name: "Liebesfilm", aliases: ["liebesfilm", "romance"]),
        .init(id: 878, name: "Science Fiction", aliases: ["science fiction"]),
        .init(id: 10770, name: "TV-Film", aliases: ["tv-film", "tv movie"]),
        .init(id: 53, name: "Thriller", aliases: ["thriller"]),
        .init(id: 10752, name: "Kriegsfilm", aliases: ["kriegsfilm", "war"]),
        .init(id: 37, name: "Western", aliases: ["western"])
    ]

    /// Only Unicode NFC, surrounding whitespace and POSIX lowercase; no fuzzy,
    /// accent, punctuation, substring or title/plot inference.
    static func normalizedName(_ value: String) -> String {
        value.precomposedStringWithCanonicalMapping
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "en_US_POSIX"))
    }

    static func id(forExactName value: String) -> Int? {
        let name = normalizedName(value)
        return catalog.first { $0.aliases.contains(name) }?.id
    }
}
