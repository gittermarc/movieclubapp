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
        let pool = response.validated(for: request.seedPlan.ids)
        let cards = MovieDiscoveryResultFilter.filteredResults(pool.results, request: request)
        let visible = Set(cards.map(\.id))
        let origins = (pool.origins ?? []).filter { visible.contains($0.movieID) }
        let title = localTitle(for: origins, plan: request.seedPlan)
        let shelf = MovieDiscoveryShelf(kind: pool.kind,
            subtitle: pool.kind.subtitle(regionCode: request.regionCode, seedTitle: title),
            results: cards, seedTitle: title, lastUpdated: pool.generatedAt, freshness: freshness,
            isPartial: isPartial, origins: origins)
        return MovieDiscoveryShelfValue(shelf: shelf, freshUntil: freshUntil, usableUntil: usableUntil,
                                        unfilteredResponse: pool)
    }

    private func localTitle(for origins: [MovieDiscoveryOrigin], plan: MovieDiscoverySeedPlan) -> String? {
        guard let id = origins.first?.seedID, origins.allSatisfy({ $0.seedID == id }),
              let index = plan.ids.firstIndex(of: id) else { return nil }
        let title = plan.titles[index]
        return title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : title
    }
}
