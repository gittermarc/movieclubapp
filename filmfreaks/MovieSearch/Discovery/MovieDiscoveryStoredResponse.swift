import Foundation

/// The only projection from public data to a subscriber's cards, including
/// disk hits, ephemeral partial responses and a fallback after an error.
nonisolated struct MovieDiscoveryStoredResponse: Sendable {
    let response: MovieDiscoveryResponse
    let freshness: TMDbMetadataCacheFreshness?
    let freshUntil: Date
    let usableUntil: Date
    let isPartial: Bool

    init(response: MovieDiscoveryResponse, freshness: TMDbMetadataCacheFreshness?,
         freshUntil: Date, usableUntil: Date, isPartial: Bool = false) {
        self.response = response
        self.freshness = isPartial ? nil : freshness
        self.freshUntil = freshUntil
        self.usableUntil = usableUntil
        self.isPartial = isPartial
    }

    func value(for request: MovieDiscoveryRequest) -> MovieDiscoveryShelfValue {
        value(for: request, ranker: nil, preserving: nil)
    }

    /// Membership work can walk a large library. The shared scheduler only
    /// awaits the local result and checks its deadline again on delivery.
    func neutralValue(for request: MovieDiscoveryRequest) async -> MovieDiscoveryShelfValue {
        await Task.detached(priority: .userInitiated) { self.value(for: request) }.value
    }

    fileprivate func value(for request: MovieDiscoveryRequest, ranker: MovieRecommendationRanker?,
                           preserving previous: MovieDiscoveryShelf?) -> MovieDiscoveryShelfValue {
        let pool = response.validated(for: request.seedPlan.ids)
        let ranked: [MovieRankedDiscovery]?
        let cards: [TMDbMovieResult]
        if pool.kind == .personalizedRecommendations {
            // A neutral preview decides whether a fallback has usable cards.
            // It must observe the same title aliases without scoring anything.
            let eligible = MovieRecommendationPool(pool, request: request)
            ranked = ranker?.external(eligible)
            cards = ranked?.map(\.result) ?? eligible.candidates.prefix(eligible.limit).map(\.result)
        } else {
            ranked = nil
            cards = MovieDiscoveryResultFilter.filteredResults(pool.results, request: request)
        }
        let visible = Set(cards.map(\.id))
        let origins = (pool.origins ?? []).filter { visible.contains($0.movieID) }
        let title = localTitle(for: origins, plan: request.seedPlan)
        let shelf = MovieDiscoveryShelf(kind: pool.kind, title: previous?.title,
            subtitle: pool.kind.subtitle(regionCode: request.regionCode, seedTitle: title),
            results: cards, seedTitle: title, lastUpdated: pool.generatedAt, freshness: freshness,
            errorMessage: previous?.errorMessage, isPartial: isPartial, origins: origins)
        return MovieDiscoveryShelfValue(shelf: shelf, freshUntil: freshUntil, usableUntil: usableUntil,
                                        unfilteredResponse: pool, rankedRecommendations: ranked)
    }

    private func localTitle(for origins: [MovieDiscoveryOrigin], plan: MovieDiscoverySeedPlan) -> String? {
        guard let id = origins.first?.seedID, origins.allSatisfy({ $0.seedID == id }),
              let index = plan.ids.firstIndex(of: id) else { return nil }
        let title = plan.titles[index]
        return title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : title
    }
}

nonisolated extension MovieDiscoveryShelfValue {
    /// The caller owns the current plan, local input and activation. Always
    /// start from the complete public pool, even when reordering existing cards.
    func ranked(for request: MovieDiscoveryRequest, input: MovieTasteInput?) -> Self {
        guard shelf.kind == .personalizedRecommendations,
              let pool = unfilteredResponse, pool.kind == shelf.kind else { return self }
        let stored = MovieDiscoveryStoredResponse(response: pool, freshness: shelf.freshness,
            freshUntil: freshUntil, usableUntil: usableUntil, isPartial: shelf.isPartial)
        let taste = pool.origins == nil ? nil : input.map { MovieTasteCalculator.calculate($0, for: .club) }
        let ranker = MovieRecommendationRanker(taste: taste, mode: .standard)
        return stored.value(for: request, ranker: ranker, preserving: shelf)
    }
}
