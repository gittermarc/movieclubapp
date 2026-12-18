import Foundation
import Testing
@testable import filmfreaks

/// Only the local transport counters and held detail operation survive a restart.
/// Every new window gets a new discovery service and the same on-disk cache.
@MainActor
final class AcceptanceJourneyDiscovery {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Club = MovieTasteClubFixture
    let detailGate = SnapshotBuildTestGate()
    let ratingClock = RatingCoordinatorTestClock()
    private(set) var details: [Int] = []
    private(set) var pages: [Int] = []
    private(set) var plans: [[Int]] = []

    func history(group: String, author: User) -> [Movie] {
        var action = Club.film(11, [Club.row(51, author, 9)])
        var drama = Club.film(12, [Club.row(52, author, 3)], genre: 18)
        action.groupId = group
        drama.groupId = group
        drama.watchedDate = Club.date.addingTimeInterval(-3_600)
        return [action, drama]
    }

    func queue(now: Date) -> MovieQuickAddEnrichmentQueue {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in try await self.detail(id) },
            fetchMovieWatchProviders: { _, _ in throw TMDbError.requestFailed },
            now: { now }))
        return MovieQuickAddEnrichmentQueue(service: .init(repository: repository))
    }

    private func detail(_ id: Int) async throws -> TMDbMovieDetails {
        details.append(id)
        try #require(id == 202)
        if details.count == 1 {
            await detailGate.wait()
            throw CancellationError()
        }
        let hit = Source.hit(id)
        return MovieMetadataTestFixtures.makeDetails(id: id, title: hit.title,
            releaseDate: hit.release_date, genres: [.init(id: 18, name: "Drama")])
    }

    func client(directory: URL, now: Date) -> MovieDiscoveryClient {
        let dependencies = MovieDiscoveryService.Dependencies(
            fetchTrendingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchNowPlayingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchTopRatedMovies: { _ in throw TMDbError.requestFailed },
            fetchPopularMovies: { _ in throw TMDbError.requestFailed },
            fetchMovieRecommendations: { seed, page in try await self.page(seed, page) },
            fetchMovieSimilar: { _, _ in throw TMDbError.requestFailed },
            now: { now })
        let service = MovieDiscoveryService(dependencies: dependencies,
            cacheStore: TMDbMetadataCacheFileStore(baseDirectory: directory))
        return MovieDiscoveryClient(kinds: [Source.kind]) { request, kinds, force in
            await self.record(request.seedPlan.ids)
            return await service.events(request: request, kinds: kinds, forceRefresh: force)
        }
    }

    private func record(_ ids: [Int]) {
        plans.append(ids)
    }

    private func page(_ seed: Int, _ page: Int) throws -> TMDbSearchResponse {
        pages.append(seed)
        try #require(page == 1)
        let results: [TMDbMovieResult]
        switch seed {
        case 11:
            results = [Source.hit(201, genres: [28]), Source.hit(203)] + (204..<209).map { Source.hit($0) }
        case 12:
            results = [Source.hit(202, genres: [18]), Source.hit(203)] + (209..<214).map { Source.hit($0) }
        case 202:
            // After completion 202 is itself a seed. Seed 12 still returns 202.
            results = [Source.hit(301)]
        default:
            Issue.record("Unexpected discovery seed in the local journey.")
            throw TMDbError.requestFailed
        }
        return .init(page: page, results: results, total_pages: 1, total_results: results.count)
    }
}
