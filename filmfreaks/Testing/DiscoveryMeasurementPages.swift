#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Local page bodies only. No ranking, profile, origin or cache entry is
/// provided to the search window. The version is independent of PR5 data.
nonisolated struct DiscoveryMeasurementPages: Codable, Equatable, Sendable {
    static let version = 1
    // Independent check for collection v1. Indices 0 and 1 are most
    // recent. Film 58 is the latest with a group verdict of ten.
    private static let expectedSeeds = [8_100_000, 8_100_058, 8_100_001]
    let responseVersion: Int
    let size: Int
    let seeds: [Int]
    let pages: [[TMDbMovieResult]]

    @MainActor
    static func prepare(count: Int) throws -> Self {
        let split = PerformanceCollection.watchedCount(count)
        let result = Self(responseVersion: version, size: count, seeds: expectedSeeds,
                          pages: (0..<3).map { page($0, split: split) })
        try result.validate(count: count)
        return result
    }

    @MainActor
    func validate(count: Int) throws {
        let split = PerformanceCollection.watchedCount(count)
        guard size == count, responseVersion == Self.version, seeds == Self.expectedSeeds,
              pages == (0..<3).map({ Self.page($0, split: split) })
        else { throw PerformanceRequest.Failure.configuration }
    }

    /// Two shared candidates, two local exclusions and sixteen independent
    /// IDs per page. Genre IDs match the six genres in PerformanceCollection.
    private static func page(_ source: Int, split: Int) -> [TMDbMovieResult] {
        let shared = [8_600_000, 8_600_001]
        // The three watched IDs have no votes in data version 1. None
        // is a seed, so the service keeps all six local exclusions.
        let known = [8_100_035 + source * 7, 8_100_000 + split + source]
        let unique = (0..<16).map { 8_600_002 + source * 16 + $0 }
        return (shared + known + unique).map { id in
            TMDbMovieResult(id: id, title: "Testkino \(id)", release_date: "2025-11-18",
                            vote_average: 6.5, poster_path: nil, genre_ids: [9_100 + id % 6])
        }
    }

    func client(directory: URL, clock: Date, meter: DiscoveryMeasurementMeter) -> MovieDiscoveryClient {
        let dependencies = MovieDiscoveryService.Dependencies(
            fetchTrendingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchNowPlayingMovies: { _, _ in throw TMDbError.requestFailed },
            fetchTopRatedMovies: { _ in throw TMDbError.requestFailed },
            fetchPopularMovies: { _ in throw TMDbError.requestFailed },
            fetchMovieRecommendations: { seed, page in
                meter.fetch(seed)
                guard page == 1, let index = seeds.firstIndex(of: seed) else { throw TMDbError.requestFailed }
                let results = pages[index]
                return TMDbSearchResponse(page: 1, results: results, total_pages: 1, total_results: results.count)
            },
            fetchMovieSimilar: { seed, _ in
                meter.fetch(seed)
                throw TMDbError.requestFailed
            },
            now: { clock })
        let service = MovieDiscoveryService(dependencies: dependencies,
            cacheStore: TMDbMetadataCacheFileStore(baseDirectory: directory))
        return MovieDiscoveryClient(kinds: [.personalizedRecommendations]) { request, kinds, force in
            meter.count("subscriptions")
            let events = await service.events(request: request, kinds: kinds, forceRefresh: force)
            return AsyncStream { continuation in
                let consumer = Task {
                    for await event in events {
                        if case .cached(_, revalidating: false) = event { meter.count("diskHits") }
                        continuation.yield(event)
                    }
                    continuation.finish()
                }
                continuation.onTermination = { _ in consumer.cancel() }
            }
        }
    }
}
#endif
