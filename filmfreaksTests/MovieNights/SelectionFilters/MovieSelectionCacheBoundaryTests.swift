import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionCacheBoundaryTests {
    @Test func cacheOnlyRepositoryDistinguishesFreshStaleExpiredMissingAndCorruptionWithoutNetworkOrWrites() async throws {
        let resources = DataSafetyResources(component: "selection-filter-cache-boundary")
        defer { try? resources.dispose() }
        let store = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let now = Date(timeIntervalSince1970: 2_000_000_000)
        let day: TimeInterval = 24 * 60 * 60
        for (id, age) in [(42, 0.0), (43, 31 * day), (44, 91 * day)] {
            await store.write(TMDbMovieDetails(id: id, title: "Cache \(id)", runtime: 120,
                vote_average: 7, genres: [.init(id: 18, name: "Drama")]),
                for: .movieDetails(movieID: id), policy: .movieDetails, now: now.addingTimeInterval(-age))
        }
        let corrupt = resources.rootURL.appendingPathComponent("TMDbMetadata", isDirectory: true)
            .appendingPathComponent(TMDbMetadataCacheKey.movieDetails(movieID: 45).fileName)
        let corruptBytes = Data("retained-invalid-cache".utf8)
        try corruptBytes.write(to: corrupt)
        let originalCache = try Data(contentsOf: resources.rootURL.appendingPathComponent("TMDbMetadata")
            .appendingPathComponent(TMDbMetadataCacheKey.movieDetails(movieID: 42).fileName))
        let probe = MovieSelectionFilterTestProbe()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                await probe.network()
                return TMDbMovieDetails(id: id, title: "Unexpected", vote_average: 0)
            },
            fetchMovieWatchProviders: { _, _ in await probe.network(); return nil },
            fetchCollectionDetails: { _ in await probe.network(); return nil },
            fetchMovieRecommendations: { _, _ in
                await probe.network()
                return TMDbSearchResponse(page: 1, results: [], total_pages: 1, total_results: 0)
            },
            fetchMovieSimilar: { _, _ in
                await probe.network()
                return TMDbSearchResponse(page: 1, results: [], total_pages: 1, total_results: 0)
            }), cacheStore: store)
        let reader = MovieSelectionCacheReader { id in
            await probe.recordRead(id)
            return await repository.cachedSelectionDetails(for: id, now: now)
        }
        let first = await reader.readBatch([42, 43, 44, 45, 46, 42])
        #expect(first[42]?.status == .fresh)
        #expect(first[43]?.status == .stale)
        #expect(first[44]?.status == .expired)
        #expect(first[45]?.status == .failed)
        #expect(first[46]?.status == .missing)
        #expect(first[43]?.cachedAt == now.addingTimeInterval(-31 * day))
        let second = await reader.readBatch([46, 45, 44, 43, 42])
        #expect(second == first)
        #expect(await probe.readIDs == [42, 43, 44, 45, 46])
        #expect(await probe.networkCalls == 0)
        #expect(try Data(contentsOf: corrupt) == corruptBytes)
        #expect(try Data(contentsOf: resources.rootURL.appendingPathComponent("TMDbMetadata")
            .appendingPathComponent(TMDbMetadataCacheKey.movieDetails(movieID: 42).fileName)) == originalCache)
    }

    @Test func overlappingCancelledConsumersShareOneCacheRead() async {
        let probe = MovieSelectionFilterTestProbe(held: true)
        let reader = MovieSelectionCacheReader { await probe.read($0) }
        let first = Task { await reader.readBatch([42]) }
        await probe.waitUntilStarted()
        first.cancel()
        let second = Task { await reader.readBatch([42]) }
        await probe.release()
        _ = await first.value
        let result = await second.value
        #expect(result[42]?.runtimeMinutes == 120)
        #expect(await probe.readIDs == [42])
        #expect(await probe.networkCalls == 0)
    }
}
