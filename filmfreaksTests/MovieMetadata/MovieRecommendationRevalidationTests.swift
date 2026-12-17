import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRecommendationRevalidationTests {
    @Test func cachedDetailsAloneDoNotConsumeTheOnlyJumpBeforeTheRefresh() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let files = DataSafetyResources(component: "search-recommendation-refresh")
        defer { try? files.dispose() }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: files.rootURL)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        await cache.write(MovieMetadataTestFixtures.makeDetails(id: 42),
                          for: .movieDetails(movieID: 42), policy: .movieDetails, now: now)
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = MovieMetadataRepositoryProbe()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in MovieMetadataTestFixtures.makeDetails(id: id) },
            fetchMovieWatchProviders: { _, _ in nil },
            fetchMovieRecommendations: { _, _ in
                await probe.recordRecommendations()
                await gate.wait()
                return MovieMetadataTestFixtures.makeSearchResponse(
                    results: [MovieMetadataTestFixtures.makeMovieResult(id: 70)])
            },
            now: { now }
        ), cacheStore: cache)
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }))
        var focus = SearchResultRecommendationFocus(target: 42)
        _ = await coordinator.loadDetails(movieID: 42, effectiveRegionCode: "DE")
        focus.finishLoading(for: 42)
        try await dataSafetyEventually("The existing detail refresh is waiting.") { gate.isHolding }
        #expect(coordinator.details?.id == 42)
        #expect(coordinator.recommendations.isEmpty)
        #expect(coordinator.isRevalidatingMetadata)
        #expect(!focus.canReveal(hasMatches: false, revalidating: coordinator.isRevalidatingMetadata))
        #expect(focus.canReveal(hasMatches: true, revalidating: coordinator.isRevalidatingMetadata))
        gate.release()
        try await dataSafetyEventually("The same refresh delivered the missing recommendations.") {
            !coordinator.isRevalidatingMetadata
        }
        #expect(coordinator.recommendations.map(\.id) == [70])
        let calls = await probe.recommendationsCount()
        #expect(calls == 1)
        #expect(focus.canReveal(hasMatches: false, revalidating: false))
        let first = focus.consume(for: 42, isCurrent: true)
        let second = focus.consume(for: 42, isCurrent: true)
        #expect(first && !second)
    }
}
