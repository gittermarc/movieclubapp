import Foundation
import Testing
@testable import filmfreaks

extension MovieDiscoveryServiceTests {
    @Test(arguments: [false, true])
    func cancellationAfterHitsIsNeverPartialOrNegative(urlCancellation: Bool) async {
        typealias Fixture = MovieDiscoveryOriginFixture
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                if seed == 11 { return self.response(Fixture.hits(for: seed)) }
                if urlCancellation { throw URLError(.cancelled) }
                throw CancellationError()
            },
            fetchMovieSimilar: { seed, _ in
                calls.append(-seed)
                return self.response([])
            },
            now: { Fixture.now }
        ), cacheStore: cache)

        let request = Fixture.request()
        let load = await service.loadShelves(request: request, kinds: [Fixture.kind])
        let key = MovieDiscoveryCacheKey.cacheKey(kind: Fixture.kind, request: request)
        let persisted = await cache.read(MovieDiscoveryResponse.self, for: key, now: Fixture.now)
        #expect(calls == [11, 12])
        #expect(load.cancelledKinds == [Fixture.kind])
        #expect(load.shelves.isEmpty)
        #expect(persisted == nil)
    }

    @Test func missingKeyStopsImmediatelyEvenAfterOneSuccessfulSource() async throws {
        typealias Fixture = MovieDiscoveryOriginFixture
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                if seed == 11 { return self.response(Fixture.hits(for: seed)) }
                throw TMDbError.missingAPIKey
            },
            fetchMovieSimilar: { seed, _ in
                calls.append(-seed)
                return self.response([])
            },
            now: { Fixture.now }
        ), cacheStore: nil)

        let load = await service.loadShelves(request: Fixture.request(), kinds: [Fixture.kind])
        let shelf = try #require(load.shelves.first)
        #expect(calls == [11, 12])
        #expect(load.cancelledKinds.isEmpty)
        #expect(shelf.errorMessage?.contains("API-Key") == true)
        #expect(shelf.results.isEmpty && !shelf.isPartial)
        #expect(shelf.freshness == nil)
    }
}
