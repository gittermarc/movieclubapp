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

    private func currentTime() -> Date { dependencies.now() }

    func events(request: MovieDiscoveryRequest,
                kinds: [MovieDiscoveryShelfKind] = MovieDiscoveryShelfKind.allCases,
                forceRefresh: Bool = false,
                revalidateStale: Bool = true) async -> AsyncStream<MovieDiscoveryShelfEvent> {
        if shelfLoader == nil {
            let source = MovieDiscoveryShelfSource(read: { [weak self] kind, transport in
                await self?.readCachedResponse(kind: kind, transport: transport)
            }, fetch: { [weak self] kind, transport in
                guard let self else {
                    return .failure(MovieDiscoveryShelfFailure(message: "Discovery wurde beendet.", isCancellation: true))
                }
                return await self.fetchStoredResponse(kind: kind, transport: transport)
            }, now: { [weak self] in await self?.currentTime() ?? .distantFuture })
            shelfLoader = MovieDiscoveryShelfLoader(source: source)
        }
        guard let shelfLoader else { return AsyncStream { $0.finish() } }
        return await shelfLoader.events(request: request, kinds: kinds,
            forceRefresh: forceRefresh, revalidateStale: revalidateStale)
    }

    /// The finite consumer reads usable stale data without revalidating. Share
    /// the row reducer so a fallback keeps its message and a partial has no TTL
    /// of its own in the persistent cache.
    func loadShelves(request: MovieDiscoveryRequest,
                     kinds: [MovieDiscoveryShelfKind] = MovieDiscoveryShelfKind.allCases,
                     forceRefresh: Bool = false) async -> MovieDiscoveryLoadResult {
        let stream = await events(request: request, kinds: kinds, forceRefresh: forceRefresh, revalidateStale: false)
        var rows: [MovieDiscoveryShelfKind: MovieDiscoveryShelfState] = [:]
        var cancelled = Set<MovieDiscoveryShelfKind>()
        for await event in stream {
            guard !Task.isCancelled else { break }
            let kind = event.kind
            if case .cancelled = event {
                cancelled.insert(kind)
                continue
            }
            let row = MovieDiscoveryShelfState(kind: kind,
                subtitle: kind.subtitle(regionCode: request.regionCode, seedTitle: nil))
            rows[kind, default: row].apply(event, at: dependencies.now())
        }
        if Task.isCancelled {
            return MovieDiscoveryLoadResult(shelves: [], usedStaleCache: false, cancelledKinds: Set(kinds))
        }
        let date = dependencies.now()
        let shelves = kinds.compactMap { kind -> MovieDiscoveryShelf? in
            guard !cancelled.contains(kind), let row = rows[kind]?.visible(at: date) else { return nil }
            if row.value == nil && row.errorMessage == nil {
                return row.shelf.reporting("Diese Reihe ist nicht mehr verfügbar.")
            }
            return row.shelf
        }
        return MovieDiscoveryLoadResult(shelves: shelves,
            usedStaleCache: shelves.contains { $0.freshness == .stale }, cancelledKinds: cancelled)
    }
}
