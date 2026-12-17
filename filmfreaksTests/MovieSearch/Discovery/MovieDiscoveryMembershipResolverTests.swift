import Testing
@testable import filmfreaks

struct MovieDiscoveryMembershipResolverTests {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Fixture = MovieRecommendationFixture
    private typealias Club = MovieTasteClubFixture

    @Test func membershipPrefersTMDbID() {
        let result = TMDbMovieResult(
            id: 42,
            title: "Different Title",
            release_date: "2024-01-01",
            vote_average: 7.0,
            poster_path: nil
        )
        let watched = [Movie(title: "Stored Title", year: "2024", tmdbId: 42)]

        let isKnown = MovieDiscoveryMembershipResolver.isKnown(
            result,
            watched: watched,
            backlog: [],
            localWatchedKeys: [],
            localBacklogKeys: []
        )

        #expect(isKnown)
    }

    @Test func membershipFallsBackToTitleAndYear() {
        let result = TMDbMovieResult(
            id: 100,
            title: "Fallback Film",
            release_date: "2024-04-01",
            vote_average: 7.0,
            poster_path: nil
        )
        let backlog = [Movie(title: "Fallback Film", year: "2024", tmdbId: nil)]

        let isKnown = MovieDiscoveryMembershipResolver.isKnown(
            result,
            watched: [],
            backlog: backlog,
            localWatchedKeys: [],
            localBacklogKeys: []
        )

        #expect(isKnown)
    }

    @Test func indexedMembershipMatchesTheExistingIDOrKeyRule() {
        let watched = Movie(id: Club.id(70), title: "Kandidat 201", year: "2023", tmdbId: 202)
        let backlog = Movie(id: Club.id(71), title: "KANDIDAT 203", year: "2023", tmdbId: 204)
        let request = MovieDiscoveryRequest(existingWatched: [watched], existingBacklog: [backlog],
            localWatchedKeys: ["kandidat 205|2023"], localBacklogKeys: ["kandidat 206|2023"], regionCode: nil)
        let index = MovieDiscoveryMembershipIndex(request)
        for id in 201..<208 {
            let hit = Source.hit(id)
            let previous = MovieDiscoveryMembershipResolver.isKnown(hit, watched: [watched], backlog: [backlog],
                localWatchedKeys: request.localWatchedKeys, localBacklogKeys: request.localBacklogKeys)
            #expect(index.isKnown(hit) == previous)
            #expect(previous == (id != 207))
        }
    }

    @Test func laterAliasesWithinAndAcrossPagesBlockTheIDBeforeSelection() throws {
        var pages = Fixture.pages
        let alias = TMDbMovieResult(id: 202, title: "Doppelgänger", release_date: "2022-05-01",
                                    vote_average: 9, poster_path: nil)
        let differentYear = TMDbMovieResult(id: 203, title: "Doppelgänger", release_date: "2021-01-01",
                                            vote_average: 9, poster_path: nil)
        pages[0].append(differentYear)
        let known = Movie(id: Club.id(72), title: "DOPPELGÄNGER", year: "2022", tmdbId: 900)
        let request = Source.request(backlog: [known], limit: 2)
        let ranker = MovieRecommendationRanker(taste: nil, mode: .explore)
        for index in [0, 1] {
            var input = pages
            input[index].append(alias)
            let response = try Fixture.response(input)
            #expect(response.results.map(\.id) == [201, 202, 203, 204])
            let pool = MovieRecommendationPool(response, request: request, hiddenIDs: [-1, 0, 204])
            let rows = ranker.external(pool)
            #expect(rows.map(\.result.id) == [201, 203])
            #expect(rows.first?.reasons.count == 1)
            #expect(rows.last?.testedSources.first?.origin.position == 3)
        }
    }

    @Test func localKeysCurrentMovieAndHiddenIDsArePrivateToEachProjection() throws {
        let response = try Fixture.response(Fixture.pages)
        let request = Source.request(limit: 2)
        let ranker = MovieRecommendationRanker(taste: nil, mode: .standard)
        let current = Movie(id: Club.id(73), title: "Kandidat 202", year: "2023", tmdbId: 204)
        let skipped = MovieRecommendationPool(response, request: request, currentMovie: current)
        #expect(ranker.external(skipped).map(\.result.id) == [201, 203])
        let local = MovieDiscoveryRequest(existingWatched: request.existingWatched, existingBacklog: [],
            localWatchedKeys: ["kandidat 202|2023"], localBacklogKeys: ["kandidat 201|2023"],
            regionCode: nil, limitPerShelf: 2)
        let filtered = MovieRecommendationPool(response, request: local, currentMovieID: 203)
        #expect(ranker.external(filtered).map(\.result.id) == [204])
        let hidden = MovieRecommendationPool(response, request: request, hiddenIDs: [202])
        #expect(ranker.external(hidden).map(\.result.id) == [204, 201])
        let untouched = MovieRecommendationPool(response, request: request)
        #expect(ranker.external(untouched).map(\.result.id) == [202, 204])
    }

    @Test func legacyArrayChecksAliasesEvenWithoutVerifiedOrigins() {
        let blocked = TMDbMovieResult(id: 201, title: "ALT", release_date: nil, vote_average: 8, poster_path: nil)
        let film = Movie(id: Club.id(74), title: "Alt", year: "n/a")
        let response = MovieDiscoveryResponse(kind: Source.kind,
            results: [Source.hit(201), Source.hit(202), blocked, Source.hit(203)], generatedAt: Source.now)
        let pool = MovieRecommendationPool(response, request: Source.request(backlog: [film], limit: 2))
        let rows = MovieRecommendationRanker(taste: nil, mode: .standard).external(pool)
        #expect(rows.map(\.result.id) == [202, 203])
        #expect(rows.allSatisfy { $0.reasons == [.general] })
    }
}
