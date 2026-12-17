import Foundation
import Testing
@testable import filmfreaks

struct MovieRecommendationProvenanceTests {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Fixture = MovieRecommendationFixture
    private typealias Club = MovieTasteClubFixture

    @Test func allSixPR02OriginsSurviveAndLocalEvidenceStaysOutOfJSON() throws {
        let request = Source.request()
        let raw = request.seedPlan.ids.map { Source.hits(for: $0) }
        let response = try Fixture.response(raw)
        let bytes = try JSONEncoder().encode(response)
        let decoded = try JSONDecoder().decode(MovieDiscoveryResponse.self, from: bytes)
        let pool = MovieRecommendationPool(decoded, request: request)
        let ranker = MovieRecommendationRanker(taste: nil, mode: .standard)
        let rows = ranker.external(pool)
        #expect(rows.map(\.result.id) == [201, 202, 203, 204])
        let origins = rows.flatMap { $0.testedSources.map(\.origin) }
        #expect(origins.count == 6)
        #expect(Set(origins) == Set(Source.origins))
        let personal = MovieRecommendationRanker(taste: try Fixture.taste(.member(Club.generous.id)),
                                                mode: .standard)
        let personalized = personal.external(pool)
        #expect(personalized != rows)
        let json = String(decoding: bytes, as: UTF8.self)
        for marker in ["Testfilm", "Mira", "kino-nord", "signal", "reasons", "score", "hiddenIDs"] {
            #expect(!json.contains(marker))
        }
        #expect(decoded == response)
    }

    @Test func oldCacheFileHasNoIndividualScoreOrFilmReason() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        _ = try disk.writeLegacy(negative: false)
        let request = disk.request(title: "Current")
        let value = try await disk.cachedValue(request)
        let response = try #require(value.unfilteredResponse)
        let pool = MovieRecommendationPool(response, request: request)
        let taste = try Fixture.taste(.club)
        let rows = MovieRecommendationRanker(taste: taste, mode: .explore).external(pool)
        #expect(rows.map(\.result.id) == [70])
        #expect(rows.first?.score == nil)
        #expect(rows.first?.reasons == [.general])
    }

    @Test func invalidPlanPreservesOrderEvenWithStrongMatchingGenres() throws {
        let response = try Fixture.response([[Source.hit(202, genres: [18]), Source.hit(201, genres: [28])]],
                                            seeds: [12, 11, 13])
        let pool = MovieRecommendationPool(response, request: Source.request())
        let taste = try Fixture.taste(.member(Club.frequent.id))
        for mode in [MovieRecommendationMode.standard, .explore] {
            let rows = MovieRecommendationRanker(taste: taste, mode: mode).external(pool)
            #expect(rows.map(\.result.id) == [202, 201])
            #expect(rows.allSatisfy { $0.reasons == [.general] && $0.score == nil })
        }
    }

    @Test func invalidFirstSlotAndRepeatedOriginsKeepBestValidPositionOnly() throws {
        let blank = TMDbMovieResult(id: 201, title: " ", release_date: nil, vote_average: 8, poster_path: nil)
        let raw = try Fixture.response([[blank, Source.hit(201, genres: [28], poster: "/valid"),
                                        Source.hit(201, genres: [18], poster: "/other")]])
        let best = try #require(raw.origins?.first)
        let later = MovieDiscoveryOrigin(movieID: 201, seedID: 11, source: .recommendations, position: 3)
        let repeated = MovieDiscoveryResponse(kind: raw.kind, results: raw.results, generatedAt: Source.now,
            seedIDs: raw.seedIDs, origins: [later, best, best])
        let ranker = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        let rows = ranker.external(MovieRecommendationPool(repeated, request: Source.request()))
        let row = try #require(rows.first)
        #expect(row.result.poster_path == "/valid")
        #expect(row.result.genre_ids == nil)
        #expect(row.testedSources.map(\.origin.position) == [2])
        #expect(row.reasons.count == 1)
        let points = try #require(row.score)
        #expect(abs(points - 185.0 / 198.0) < 1e-12)
    }

    @Test func unresolvableSeedDoesNotBorrowAProfileByExternalID() throws {
        let first = Club.history[0]
        var sameExternal = first
        sameExternal.id = Club.id(75)
        var foreign = first
        foreign.groupId = "kino-sued"
        let response = try Fixture.response([[Source.hit(201)]], seeds: [11])
        let ranker = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        for watched in [[first, sameExternal], [first, first], [foreign], [sameExternal]] {
            let request = MovieDiscoveryRequest(existingWatched: watched, existingBacklog: [],
                localWatchedKeys: [], localBacklogKeys: [], regionCode: nil)
            let rows = ranker.external(MovieRecommendationPool(response, request: request))
            let row = try #require(rows.first)
            #expect(row.score == 1)
            #expect(row.testedSources.first?.signal == nil)
            #expect(row.testedSources.first?.origin.seedID == 11)
        }
    }

    @Test func anExplicitGroupMismatchAlsoBlocksFeatureReasons() throws {
        var foreign = Club.history[0]
        foreign.groupId = "kino-sued"
        let request = MovieDiscoveryRequest(existingWatched: [foreign], existingBacklog: [],
            localWatchedKeys: [], localBacklogKeys: [], regionCode: nil)
        let response = try Fixture.response([[Source.hit(201, genres: [28])]], seeds: [11])
        let pool = MovieRecommendationPool(response, request: request)
        let ranker = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        let neutral = MovieRecommendationRanker(taste: nil, mode: .standard).external(pool)
        #expect(neutral.map(\.result.id) == [201])
        #expect(ranker.external(pool) == neutral)
    }
}
