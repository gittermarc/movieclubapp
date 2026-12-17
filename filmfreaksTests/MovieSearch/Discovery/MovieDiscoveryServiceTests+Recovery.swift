import Foundation
import Testing
@testable import filmfreaks

extension MovieDiscoveryServiceTests {
    private typealias History = MovieDiscoveryOriginFixture

    @Test(arguments: [false, true])
    func mixedFailureContinuesAndDoesNotPersistPartialHits(oldNegative: Bool) async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        let request = History.request()
        let key = MovieDiscoveryCacheKey.cacheKey(kind: History.kind, request: request)
        if oldNegative {
            let saved = History.now.addingTimeInterval(-60)
            let empty = MovieDiscoveryResponse(kind: History.kind, results: [], generatedAt: saved)
            await cache.write(empty, for: key, policy: .negativeRecommendations, now: saved, isNegative: true)
        }
        let before = await cache.read(MovieDiscoveryResponse.self, for: key, now: History.now)
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                if seed == 12 { throw TMDbError.requestFailed }
                return self.response(History.hits(for: seed))
            },
            now: { History.now }
        ), cacheStore: cache)

        let load = await service.loadShelves(request: request, kinds: [History.kind], forceRefresh: true)
        let shelf = try #require(load.shelves.first)
        let after = await cache.read(MovieDiscoveryResponse.self, for: key, now: History.now)
        let expected = History.origins.filter { $0.seedID != 12 }
        #expect(calls == [11, 12, 13])
        #expect(shelf.results.map(\.id) == [201, 202, 204])
        #expect(shelf.origins == expected)
        #expect(shelf.isPartial)
        #expect(shelf.errorMessage?.isEmpty == false)
        #expect(shelf.freshness == nil)
        #expect(!load.usedStaleCache)
        #expect(before?.entry == after?.entry)
    }

    @Test(arguments: [false, true])
    func fullPositiveFallbackMustStillBeUsableWhenTheSourceFails(expiresDuringFetch: Bool) async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        let request = History.request()
        let key = MovieDiscoveryCacheKey.cacheKey(kind: History.kind, request: request)
        let saved = History.now.addingTimeInterval(-7 * 86_400)
        let complete = MovieDiscoveryResponse(kind: History.kind, results: [History.hit(205)], generatedAt: saved)
        await cache.write(complete, for: key, policy: .recommendations, now: saved)
        var clock = History.now
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                if seed == 12 {
                    if expiresDuringFetch { clock = History.now.addingTimeInterval(1) }
                    throw TMDbError.requestFailed
                }
                return self.response(seed == 13 ? [History.hit(204)] : [])
            },
            now: { clock }
        ), cacheStore: cache)

        let load = await service.loadShelves(request: request, kinds: [History.kind], forceRefresh: true)
        let shelf = try #require(load.shelves.first)
        let retained = await cache.read(MovieDiscoveryResponse.self, for: key, now: clock)
        #expect(retained?.payload == complete)
        #expect(retained?.entry.createdAt == saved)
        #expect(shelf.errorMessage?.isEmpty == false)
        #expect(shelf.isPartial == expiresDuringFetch)
        #expect(load.usedStaleCache == !expiresDuringFetch)
        if expiresDuringFetch {
            #expect(shelf.results.map(\.id) == [204])
            #expect(shelf.freshness == nil)
        } else {
            #expect(shelf.results.map(\.id) == [205])
            #expect(shelf.freshness == .stale)
        }
    }

    @Test(arguments: [false, true])
    func failureWithoutHitsMustNotTriggerSimilarOrWriteNegative(unusablePage: Bool) async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                if seed != 11 { return self.response([]) }
                if unusablePage { return self.response([History.hit(-1)]) }
                throw TMDbError.requestFailed
            },
            fetchMovieSimilar: { seed, _ in
                calls.append(-seed)
                return self.response([])
            },
            now: { History.now }
        ), cacheStore: cache)

        let request = History.request()
        let load = await service.loadShelves(request: request, kinds: [History.kind])
        let shelf = try #require(load.shelves.first)
        let key = MovieDiscoveryCacheKey.cacheKey(kind: History.kind, request: request)
        let persisted = await cache.read(MovieDiscoveryResponse.self, for: key, now: History.now)
        #expect(calls == [11, 12, 13])
        #expect(shelf.results.isEmpty && shelf.errorMessage != nil)
        #expect(!shelf.isPartial)
        #expect(shelf.freshness == nil)
        #expect(persisted == nil)
    }
}
