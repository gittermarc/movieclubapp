import Foundation

nonisolated struct MovieDiscoveryShelf: Identifiable, Codable, Equatable, Sendable {
    let kind: MovieDiscoveryShelfKind
    let title: String
    let subtitle: String?
    let results: [TMDbMovieResult]
    let seedTitle: String?
    let lastUpdated: Date?
    let freshness: TMDbMetadataCacheFreshness?
    let errorMessage: String?
    let isPartial: Bool
    let origins: [MovieDiscoveryOrigin]

    var id: String { kind.rawValue }

    init(
        kind: MovieDiscoveryShelfKind,
        title: String? = nil,
        subtitle: String? = nil,
        results: [TMDbMovieResult],
        seedTitle: String? = nil,
        lastUpdated: Date? = nil,
        freshness: TMDbMetadataCacheFreshness? = nil,
        errorMessage: String? = nil,
        isPartial: Bool = false,
        origins: [MovieDiscoveryOrigin] = []
    ) {
        self.kind = kind
        self.title = title ?? kind.title
        self.subtitle = subtitle
        self.results = results
        self.seedTitle = seedTitle
        self.lastUpdated = lastUpdated
        self.freshness = isPartial ? nil : freshness
        self.errorMessage = errorMessage
        self.isPartial = isPartial
        self.origins = origins
    }

    var hasVisibleContent: Bool { !results.isEmpty }

    func reporting(_ message: String?, freshness updated: TMDbMetadataCacheFreshness? = nil) -> Self {
        Self(kind: kind, title: title, subtitle: subtitle, results: results, seedTitle: seedTitle,
             lastUpdated: lastUpdated, freshness: updated ?? freshness, errorMessage: message,
             isPartial: isPartial, origins: origins)
    }
}

nonisolated struct MovieDiscoveryLoadResult: Equatable, Sendable {
    let shelves: [MovieDiscoveryShelf]
    let usedStaleCache: Bool
    let cancelledKinds: Set<MovieDiscoveryShelfKind>

    init(shelves: [MovieDiscoveryShelf], usedStaleCache: Bool,
         cancelledKinds: Set<MovieDiscoveryShelfKind> = []) {
        self.shelves = shelves
        self.usedStaleCache = usedStaleCache
        self.cancelledKinds = cancelledKinds
    }
}
