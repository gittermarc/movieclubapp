#if DEBUG
import Combine
import Foundation

/// One fixture per shell. Requests cross the real service, cache and loader.
/// The counters distinguish a local reordering from a new subscription or fetch.
@MainActor
final class AppShellUITestRecommendations: ObservableObject {
    private typealias DataSet = AppShellUITestRecommendationData
    private let root: URL
    let holdsFirst: Bool
    @Published private(set) var subscriptions = 0
    @Published private(set) var popularSubscriptions = 0
    @Published private(set) var requests = 0
    @Published private(set) var details = 0
    @Published private(set) var quick = 0
    @Published private(set) var held = false
    @Published private(set) var returned = false
    private var released = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(root: URL, holdsFirst: Bool = false) {
        self.root = root.appendingPathComponent("ClubRecommendations", isDirectory: true)
        self.holdsFirst = holdsFirst
    }

    nonisolated private func makeService(using cache: TMDbMetadataCacheFileStore,
                                         popularIDs: [Int]) -> MovieDiscoveryService {
        MovieDiscoveryService(dependencies: .init(
            fetchTrendingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchNowPlayingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchTopRatedMovies: { _ in throw TMDbError.requestFailed },
            fetchPopularMovies: { _ in DataSet.response(popularIDs.map(DataSet.hit)) },
            fetchMovieRecommendations: { seed, page in
                try await self.fetch(seed: seed, page: page)
            },
            fetchMovieSimilar: { _, _ in throw TMDbError.requestFailed },
            now: { DataSet.now }
        ), cacheStore: cache)
    }

    func makeModel(movies: [Movie], backlog: [Movie]) -> MovieSearchViewModel {
        let popularIDs = AppShellUITestConfiguration.personalRecommendations
            ? Array(953_001..<953_013) : [951_001]
        let service = makeService(using: cache("Discovery"), popularIDs: popularIDs)
        let client = MovieDiscoveryClient(kinds: [.personalizedRecommendations, .popular]) { request, kinds, force in
            await self.recordSubscriptions(kinds)
            return await service.events(request: request, kinds: kinds, forceRefresh: force)
        }
        let repository = makeRepository(forQuickAdd: false)
        return MovieSearchViewModel(existingWatched: movies, existingBacklog: backlog, dependencies: .init(
            searchMoviesPaged: { _, _ in DataSet.response([DataSet.hit(951_001)]) },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: client, now: { DataSet.now },
            makeSearchMetadata: {
                MovieMetadataLoadCoordinator(dependencies: .init(repository: repository,
                    ingestPopularityFromCredits: { _, _ in }))
            }
        ))
    }

    private func recordSubscriptions(_ kinds: [MovieDiscoveryShelfKind]) {
        if kinds.contains(.personalizedRecommendations) { subscriptions += 1 }
        if kinds.contains(.popular) { popularSubscriptions += 1 }
    }

    private func fetch(seed: Int, page: Int) throws -> TMDbSearchResponse {
        requests += 1
        return try DataSet.recommendations(seed: seed, page: page)
    }

    func cache(_ name: String) -> TMDbMetadataCacheFileStore {
        TMDbMetadataCacheFileStore(baseDirectory: root.appendingPathComponent(name, isDirectory: true))
    }

    func recordQuickAdd() { quick += 1 }

    func detailResponse(_ id: Int) async -> TMDbSearchResponse {
        details += 1
        if !released && id == 951_001 && holdsFirst {
            // Hold the repository reply across dismissal. A retired consumer
            // must reject this answer even when its transport ignores cancellation.
            await withCheckedContinuation { waiter in
                waiters.append(waiter)
                held = true
            }
            returned = true
        }
        return DataSet.response(id == 951_002 || id == 952_001 ? [] : [DataSet.hit(952_001)])
    }

    func release() {
        released = true
        held = false
        let pending = waiters
        waiters.removeAll()
        for waiter in pending { waiter.resume() }
    }
}
#endif
