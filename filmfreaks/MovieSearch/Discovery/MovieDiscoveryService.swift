import Foundation

actor MovieDiscoveryService {
    let dependencies: Dependencies
    let cacheStore: TMDbMetadataCacheFileStore?
    private var shelfLoader: MovieDiscoveryShelfLoader?

    init(dependencies: Dependencies = .live,
         cacheStore: TMDbMetadataCacheFileStore? = TMDbMetadataCacheFileStore()) {
        self.dependencies = dependencies
        self.cacheStore = cacheStore
    }

    func events(request: MovieDiscoveryRequest,
                kinds: [MovieDiscoveryShelfKind] = MovieDiscoveryShelfKind.allCases,
                forceRefresh: Bool = false,
                revalidateStale: Bool = true) async -> AsyncStream<MovieDiscoveryShelfEvent> {
        if shelfLoader == nil {
            let source = MovieDiscoveryShelfSource(read: { [weak self] kind, request in
                await self?.readCachedResponse(kind: kind, request: request)
            }, fetch: { [weak self] kind, request in
                guard let self else { return .failure(MovieDiscoveryShelfFailure(message: "Discovery wurde beendet.")) }
                return await self.fetchStoredResponse(kind: kind, request: request)
            })
            shelfLoader = MovieDiscoveryShelfLoader(source: source)
        }
        guard let shelfLoader else { return AsyncStream { $0.finish() } }
        return await shelfLoader.events(request: request, kinds: kinds,
            forceRefresh: forceRefresh, revalidateStale: revalidateStale)
    }

    /// Compatibility for finite aggregate consumers. The UI consumes events
    /// directly. This entry preserves the old cache-first/no-revalidation policy.
    func loadShelves(request: MovieDiscoveryRequest,
                     kinds: [MovieDiscoveryShelfKind] = MovieDiscoveryShelfKind.allCases,
                     forceRefresh: Bool = false) async -> MovieDiscoveryLoadResult {
        let stream = await events(request: request, kinds: kinds, forceRefresh: forceRefresh, revalidateStale: false)
        var shelves: [MovieDiscoveryShelfKind: MovieDiscoveryShelf] = [:]
        var usedStale = false
        for await event in stream {
            guard !Task.isCancelled else { break }
            switch event {
            case .loading: break
            case .cached(let value, _), .loaded(let value):
                shelves[event.kind] = value.shelf
                usedStale = usedStale || value.shelf.freshness == .stale
            case .failed(let kind, let message, let fallback):
                shelves[kind] = fallback?.shelf ?? MovieDiscoveryShelf(kind: kind,
                    subtitle: kind.subtitle(regionCode: request.regionCode, seedTitle: nil),
                    results: [], errorMessage: message)
                usedStale = usedStale || fallback?.shelf.freshness == .stale
            }
        }
        return MovieDiscoveryLoadResult(shelves: kinds.compactMap { shelves[$0] }, usedStaleCache: usedStale)
    }
}
