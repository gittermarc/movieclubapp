import Foundation
import Testing
@testable import filmfreaks

/// Count subscriptions independently from the real service's page requests.
/// All deadlines and page results are controlled by this test owner.
@MainActor
final class MovieSearchClubTestTransport {
    private typealias Source = MovieDiscoveryOriginFixture
    let clock = MovieDiscoveryLoaderTestSource()
    private(set) var subscriptions: [MovieDiscoveryShelfKind] = []
    private(set) var plans: [[Int]] = []
    private(set) var calls: [Int] = []
    private(set) var popularCalls = 0
    var failingSeeds = Set<Int>()
    var gate: SnapshotBuildTestGate?

    func service(directory: URL) -> MovieDiscoveryService {
        let dependencies = MovieDiscoveryService.Dependencies(
            fetchTrendingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchNowPlayingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchTopRatedMovies: { _ in throw TMDbError.requestFailed },
            fetchPopularMovies: { page in await self.popular(page: page) },
            fetchMovieRecommendations: { seed, page in try await self.page(seed: seed, page: page) },
            fetchMovieSimilar: { _, _ in
                Issue.record("The fixture never has three successful empty pages.")
                throw TMDbError.requestFailed
            },
            now: clock.now
        )
        return MovieDiscoveryService(dependencies: dependencies,
                                     cacheStore: TMDbMetadataCacheFileStore(baseDirectory: directory))
    }

    func client(service: MovieDiscoveryService, loader: MovieDiscoveryShelfLoader? = nil,
                includePopular: Bool = false) -> MovieDiscoveryClient {
        let kinds: [MovieDiscoveryShelfKind] = includePopular ? [Source.kind, .popular] : [Source.kind]
        return MovieDiscoveryClient(kinds: kinds) { request, selected, force in
            await self.record(selected, seeds: request.seedPlan.ids)
            if let loader {
                return await loader.events(request: request, kinds: selected,
                                           forceRefresh: force, revalidateStale: true)
            }
            return await service.events(request: request, kinds: selected, forceRefresh: force)
        }
    }

    private func record(_ kinds: [MovieDiscoveryShelfKind], seeds: [Int]) {
        subscriptions.append(contentsOf: kinds)
        if kinds.contains(Source.kind) { plans.append(seeds) }
    }

    private func popular(page: Int) -> TMDbSearchResponse {
        popularCalls += 1
        return TMDbSearchResponse(page: page, results: [Source.hit(301)], total_pages: 1, total_results: 1)
    }

    private func page(seed: Int, page: Int) async throws -> TMDbSearchResponse {
        calls.append(seed)
        if let gate { await gate.holdFirstBuild() }
        if failingSeeds.contains(seed) { throw TMDbError.requestFailed }
        let results: [TMDbMovieResult]
        switch seed {
        case 11: results = [Source.hit(201, genres: [28])]
        case 12: results = [Source.hit(202, genres: [18])]
        case 13: results = []
        default: throw TMDbError.requestFailed
        }
        return TMDbSearchResponse(page: page, results: results, total_pages: 1, total_results: results.count)
    }
}
