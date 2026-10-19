import Foundation

/// Transient delivery values. Persisted response payloads and keys are unchanged.
nonisolated struct MovieDiscoveryShelfValue: Equatable, Sendable {
    let shelf: MovieDiscoveryShelf
    let freshUntil: Date
    let usableUntil: Date

    func isUsable(at date: Date) -> Bool { date <= usableUntil }
}

nonisolated enum MovieDiscoveryShelfEvent: Equatable, Sendable {
    case loading(MovieDiscoveryShelfKind)
    case cached(MovieDiscoveryShelfValue, revalidating: Bool)
    case loaded(MovieDiscoveryShelfValue)
    case failed(MovieDiscoveryShelfKind, message: String, fallback: MovieDiscoveryShelfValue?)

    var kind: MovieDiscoveryShelfKind {
        switch self {
        case .loading(let kind), .failed(let kind, _, _): return kind
        case .cached(let value, _), .loaded(let value): return value.shelf.kind
        }
    }
}

/// Unfiltered public response shared by a flight; each consumer is filtered
/// against its own complete request before receiving a presentation value.
nonisolated struct MovieDiscoveryStoredResponse: Sendable {
    let response: MovieDiscoveryResponse
    let freshness: TMDbMetadataCacheFreshness
    let freshUntil: Date
    let usableUntil: Date

    func value(for request: MovieDiscoveryRequest) -> MovieDiscoveryShelfValue {
        let shelf = MovieDiscoveryShelf(kind: response.kind,
            subtitle: response.kind.subtitle(regionCode: request.regionCode, seedTitle: response.seedTitle),
            results: MovieDiscoveryResultFilter.filteredResults(response.results, request: request),
            seedTitle: response.seedTitle, lastUpdated: response.generatedAt, freshness: freshness)
        return MovieDiscoveryShelfValue(shelf: shelf, freshUntil: freshUntil, usableUntil: usableUntil)
    }
}

nonisolated struct MovieDiscoveryShelfFailure: Error, Sendable {
    let message: String
}

nonisolated struct MovieDiscoveryShelfSource: Sendable {
    let read: @Sendable (MovieDiscoveryShelfKind, MovieDiscoveryRequest) async -> MovieDiscoveryStoredResponse?
    let fetch: @Sendable (MovieDiscoveryShelfKind, MovieDiscoveryRequest) async -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>
}
