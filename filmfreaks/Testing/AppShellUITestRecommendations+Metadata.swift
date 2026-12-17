#if DEBUG
import Foundation

extension AppShellUITestRecommendations {
    func quickAddQueue() -> MovieQuickAddEnrichmentQueue {
        MovieQuickAddEnrichmentQueue(service: .init(repository: makeRepository(forQuickAdd: true)))
    }

    /// One local detail response per opening, with no optional detail disk
    /// cache. The QuickAdd file path belongs to this shell session alone.
    func makeRepository(forQuickAdd: Bool) -> TMDbMetadataRepository {
        typealias DataSet = AppShellUITestRecommendationData
        return TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                if forQuickAdd { await self.recordQuickAdd() }
                return DataSet.details(id)
            },
            fetchMovieWatchProviders: { _, _ in
                TMDbWatchProvidersCountry(link: nil, flatrate: [
                    TMDbWatchProvider(provider_id: 910, provider_name: "Teststream",
                                      logo_path: nil, display_priority: 1)
                ], ads: nil, free: nil, rent: nil, buy: nil)
            },
            fetchCollectionDetails: { _ in nil },
            fetchMovieRecommendations: { id, _ in await self.detailResponse(id) },
            fetchMovieSimilar: { _, _ in DataSet.response([]) },
            now: { DataSet.now }
        ), cacheStore: forQuickAdd ? cache("QuickAdd") : nil)
    }
}
#endif
