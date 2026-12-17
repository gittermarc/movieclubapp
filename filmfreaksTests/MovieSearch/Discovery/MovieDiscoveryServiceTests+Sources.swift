import Foundation
import Testing
@testable import filmfreaks

extension MovieDiscoveryServiceTests {
    private typealias Source = MovieDiscoveryOriginFixture

    @Test func invalidAndRepeatedSeedsNeverReachEitherEndpoint() async {
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                return self.response([Source.hit(201)])
            },
            fetchMovieSimilar: { seed, _ in
                calls.append(-seed)
                return self.response([])
            },
            now: { Source.now }
        ), cacheStore: nil)

        let ids: [Int?] = [-1, nil, 0, 42, 42, 43]
        let watched = ids.enumerated().map { index, id in
            Movie(id: MovieTasteClubFixture.id(UInt8(index)), title: "Test \(index)", year: "2021",
                  watchedDate: Source.now.addingTimeInterval(-Double(index)), tmdbId: id)
        }
        for movies in [Array(watched.prefix(3)), watched] {
            let request = MovieDiscoveryRequest(existingWatched: movies, existingBacklog: [],
                                                localWatchedKeys: [], localBacklogKeys: [], regionCode: "DE")
            _ = await service.loadShelves(request: request, kinds: [Source.kind])
        }
        #expect(calls == [42, 43])
    }

    @Test func poolExceedsTwelveCardsAndConflictingGenresBecomeUnknown() async throws {
        let ids = Array(201..<215)
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                if seed == 11 { return self.response(ids.map { Source.hit($0, genres: [28]) }) }
                if seed == 12 { return self.response([Source.hit(201, genres: [18])]) }
                return self.response([])
            },
            now: { Source.now }
        ), cacheStore: nil)
        defer { withExtendedLifetime(service) {} }
        let stream = await service.events(request: Source.request(), kinds: [Source.kind])
        var delivery: MovieDiscoveryShelfValue?
        for await event in stream {
            if case .loaded(let value) = event { delivery = value }
        }
        let value = try #require(delivery)
        let pool = try #require(value.unfilteredResponse)
        #expect(value.shelf.results.map(\.id) == Array(ids.prefix(12)))
        #expect(pool.results.map(\.id) == ids)
        #expect(pool.origins?.count == 15)
        #expect(pool.results.first?.genre_ids == nil)
        #expect(pool.results.last?.genre_ids == [28])
    }

    @Test func rawBudgetCountsDuplicatesBeforeDeduplication() async throws {
        var calls: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                calls.append(seed)
                return self.response(Array(repeating: Source.hit(seed + 190), count: 40))
            },
            now: { Source.now }
        ), cacheStore: nil)

        let load = await service.loadShelves(request: Source.request(), kinds: [Source.kind])
        let shelf = try #require(load.shelves.first)
        #expect(calls == [11, 12])
        #expect(shelf.results.map(\.id) == [201, 202])
        #expect(shelf.origins == [
            MovieDiscoveryOrigin(movieID: 201, seedID: 11, source: .recommendations, position: 1),
            MovieDiscoveryOrigin(movieID: 202, seedID: 12, source: .recommendations, position: 1)
        ])
        #expect(!shelf.isPartial)
    }

    @Test func invalidRepresentationsDoNotShiftOriginalPositionsOrSupplyFacts() async throws {
        let blank = TMDbMovieResult(id: 201, title: " ", release_date: nil,
                                    vote_average: 3, poster_path: nil, genre_ids: [18])
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in
                guard seed == 11 else { return self.response([]) }
                return self.response([Source.hit(0), blank, Source.hit(201), Source.hit(201)])
            },
            now: { Source.now }
        ), cacheStore: nil)

        let load = await service.loadShelves(request: Source.request(), kinds: [Source.kind])
        let shelf = try #require(load.shelves.first)
        #expect(shelf.results == [Source.hit(201)])
        #expect(shelf.origins == [MovieDiscoveryOrigin(movieID: 201, seedID: 11, source: .recommendations, position: 3)])
    }

    @Test func whollyFilteredRawHitsStayPositiveAndNeverTriggerSimilar() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        var similar: [Int] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, _ in self.response(seed == 11 ? [Source.hit(201)] : []) },
            fetchMovieSimilar: { seed, _ in
                similar.append(seed)
                return self.response([Source.hit(202)])
            },
            now: { Source.now }
        ), cacheStore: cache)
        let request = Source.request(backlog: [MovieTasteClubFixture.film(201, [])])
        let load = await service.loadShelves(request: request, kinds: [Source.kind])
        let key = MovieDiscoveryCacheKey.cacheKey(kind: Source.kind, request: request)
        let persisted = await cache.read(MovieDiscoveryResponse.self, for: key, now: Source.now)
        #expect(similar.isEmpty)
        #expect(load.shelves.first?.results.isEmpty == true)
        #expect(persisted?.entry.isNegative == false)
        #expect(persisted?.payload?.results.map(\.id) == [201])
    }

    @Test func confirmedEmptyRequiresThreeSuccessesAndOneEmptySimilarPage() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        var calls: [String] = []
        let service = MovieDiscoveryService(dependencies: makeDependencies(
            fetchMovieRecommendations: { seed, page in
                calls.append("recommendations-\(seed)-\(page)")
                return self.response([])
            },
            fetchMovieSimilar: { seed, page in
                calls.append("similar-\(seed)-\(page)")
                return self.response([])
            },
            now: { Source.now }
        ), cacheStore: cache)

        let request = Source.request()
        let load = await service.loadShelves(request: request, kinds: [Source.kind])
        let shelf = try #require(load.shelves.first)
        let key = MovieDiscoveryCacheKey.cacheKey(kind: Source.kind, request: request)
        let persisted = await cache.read(MovieDiscoveryResponse.self, for: key, now: Source.now)
        _ = await service.loadShelves(request: request, kinds: [Source.kind])
        #expect(calls == ["recommendations-11-1", "recommendations-12-1", "recommendations-13-1", "similar-11-1"])
        #expect(shelf.results.isEmpty && shelf.errorMessage == nil)
        #expect(shelf.seedTitle == nil)
        #expect(!shelf.isPartial)
        #expect(persisted?.entry.isNegative == true)
        #expect(persisted?.entry.expiresAt == Source.now.addingTimeInterval(21_600))
        #expect(persisted?.entry.staleUntil == Source.now.addingTimeInterval(86_400))
    }

    @Test func tmdbPageCanCarryGenresWithoutRequiringThem() throws {
        let data = Data("""
        {"page":1,"total_pages":1,"total_results":2,"results":[
          {"id":201,"title":"Erster","vote_average":7.5,"genre_ids":[28,12]},
          {"id":202,"title":"Zweiter","vote_average":5.5}
        ]}
        """.utf8)
        let page = try JSONDecoder().decode(TMDbSearchResponse.self, from: data)
        #expect(page.results.map(\.id) == [201, 202])
        #expect(page.results.first?.genre_ids == [28, 12])
        #expect(page.results.last?.genre_ids == nil)
    }
}
