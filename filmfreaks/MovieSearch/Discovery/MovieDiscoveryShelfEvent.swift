import Foundation

/// Consumer-local, transient. The public pool precedes membership filtering and the card limit.
nonisolated struct MovieDiscoveryShelfValue: Equatable, Sendable {
    let shelf: MovieDiscoveryShelf
    let freshUntil: Date
    let usableUntil: Date
    let unfilteredResponse: MovieDiscoveryResponse?
    /// Only the window's projection carries reasons. Neither the Codable shelf
    /// nor the shared response can encode them.
    let rankedRecommendations: [MovieRankedDiscovery]?
    let exploration: MovieDiscoveryExploration?

    init(shelf: MovieDiscoveryShelf, freshUntil: Date, usableUntil: Date,
         unfilteredResponse: MovieDiscoveryResponse? = nil,
         rankedRecommendations: [MovieRankedDiscovery]? = nil,
         exploration: MovieDiscoveryExploration? = nil) {
        self.shelf = shelf
        self.freshUntil = freshUntil
        self.usableUntil = usableUntil
        self.unfilteredResponse = unfilteredResponse
        self.rankedRecommendations = rankedRecommendations
        self.exploration = exploration
    }

    func isUsable(at date: Date) -> Bool { date <= usableUntil && shelf.freshness != .expired }

    func at(_ date: Date) -> Self? {
        guard isUsable(at: date) else { return nil }
        guard date > freshUntil, shelf.freshness == .fresh else { return self }
        return Self(shelf: shelf.reporting(shelf.errorMessage, freshness: .stale),
                    freshUntil: freshUntil, usableUntil: usableUntil, unfilteredResponse: unfilteredResponse,
                    rankedRecommendations: rankedRecommendations, exploration: exploration)
    }
}

/// A second selection over the very same scores. Never part of the public
/// response, and subject to the lifetime of the enclosing window value.
nonisolated struct MovieDiscoveryExploration: Equatable, Sendable {
    let shelf: MovieDiscoveryShelf
    let ranked: [MovieRankedDiscovery]
}

nonisolated extension MovieDiscoveryShelfValue {
    func presenting(_ mode: MovieRecommendationMode) -> Self {
        guard mode == .explore, shelf.kind == .personalizedRecommendations,
              let exploration else { return self }
        let selected = exploration.shelf.reporting(shelf.errorMessage, freshness: shelf.freshness)
        return Self(shelf: selected, freshUntil: freshUntil, usableUntil: usableUntil,
                    unfilteredResponse: unfilteredResponse, rankedRecommendations: exploration.ranked,
                    exploration: exploration)
    }
}

nonisolated enum MovieDiscoveryShelfEvent: Equatable, Sendable {
    case loading(MovieDiscoveryShelfKind)
    case cached(MovieDiscoveryShelfValue, revalidating: Bool)
    case loaded(MovieDiscoveryShelfValue)
    case partial(MovieDiscoveryShelfValue, message: String)
    case failed(MovieDiscoveryShelfKind, message: String, fallback: MovieDiscoveryShelfValue?)
    case cancelled(MovieDiscoveryShelfKind)

    var kind: MovieDiscoveryShelfKind {
        switch self {
        case .loading(let kind), .failed(let kind, _, _), .cancelled(let kind): return kind
        case .cached(let value, _), .loaded(let value), .partial(let value, _): return value.shelf.kind
        }
    }
}

nonisolated struct MovieDiscoveryShelfFailure: Error, Sendable {
    let message: String
    let isCancellation: Bool
    let partial: MovieDiscoveryStoredResponse?

    init(message: String, isCancellation: Bool = false, partial: MovieDiscoveryStoredResponse? = nil) {
        self.message = message
        self.isCancellation = isCancellation
        self.partial = partial
    }
}

nonisolated struct MovieDiscoveryShelfSource: Sendable {
    let read: @Sendable (MovieDiscoveryShelfKind, MovieDiscoveryTransport) async -> MovieDiscoveryStoredResponse?
    let fetch: @Sendable (MovieDiscoveryShelfKind, MovieDiscoveryTransport) async -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>
    let now: @Sendable () async -> Date
}
