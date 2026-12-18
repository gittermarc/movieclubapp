import Testing
@testable import filmfreaks

struct MovieDiscoveryResultFilterTests {

    @Test func filterDeduplicatesAndRemovesKnownMovies() {
        let known = Movie(title: "Known", year: "2024", tmdbId: 1)
        let request = MovieDiscoveryRequest(
            existingWatched: [known],
            existingBacklog: [],
            localWatchedKeys: [],
            localBacklogKeys: [],
            regionCode: "DE",
            limitPerShelf: 10
        )

        let filtered = MovieDiscoveryResultFilter.filteredResults(
            [
                result(id: 1, title: "Known"),
                result(id: 2, title: "Fresh"),
                result(id: 2, title: "Fresh Duplicate"),
                result(id: 3, title: "Also Fresh")
            ],
            request: request
        )

        #expect(filtered.map(\.id) == [2, 3])
    }

    @Test func filterRespectsLimit() {
        let request = MovieDiscoveryRequest(
            existingWatched: [],
            existingBacklog: [],
            localWatchedKeys: [],
            localBacklogKeys: [],
            regionCode: "DE",
            limitPerShelf: 2
        )

        let filtered = MovieDiscoveryResultFilter.filteredResults(
            [
                result(id: 1, title: "One"),
                result(id: 2, title: "Two"),
                result(id: 3, title: "Three")
            ],
            request: request
        )

        #expect(filtered.map(\.id) == [1, 2])
    }

    @Test func sameRawPagesKeepOldXYButRankYWBeforeLimiting() throws {
        let pages = MovieRecommendationFixture.pages
        let request = MovieDiscoveryOriginFixture.request(limit: 2)
        #expect(request.seedPlan.ids == [11, 12, 13])
        let old = MovieDiscoveryResultFilter.filteredResults(pages.flatMap { $0 }, request: request)
        #expect(old.map(\.id) == [201, 202])

        let response = try MovieRecommendationFixture.response(pages)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: MovieDiscoveryOriginFixture.now, usableUntil: MovieDiscoveryOriginFixture.now)
        let value = stored.value(for: request)
        #expect(value.shelf.results == old)
        let publicPool = try #require(value.unfilteredResponse)
        #expect(publicPool.results.map(\.id) == [201, 202, 203, 204])
        let pool = MovieRecommendationPool(publicPool, request: request)
        let ranked = MovieRecommendationRanker(taste: nil, mode: .standard).external(pool)
        #expect(ranked.map(\.result.id) == [202, 204])
        let y = try #require(ranked.first)
        #expect(y.result.poster_path == "/first")
        #expect(y.testedSources.map(\.origin.seedID) == [11, 12])
        #expect(y.testedSources.map(\.origin.position) == [2, 1])
        #expect(y.reasons.last == .multipleSources(seedIDs: [11, 12], additionalPoints: 1))
        for row in ranked {
            let points = try #require(row.score)
            #expect(abs(points - 21.0 / 11.0) < 1e-12)
            #expect(row.reasons.count == 3)
        }
    }

    @Test func laterPageCanPromoteAHitBeyondTheFirstTwelve() throws {
        let first = (201..<214).map { MovieDiscoveryOriginFixture.hit($0) }
        let response = try MovieRecommendationFixture.response([first, [MovieDiscoveryOriginFixture.hit(213)]])
        let request = MovieDiscoveryOriginFixture.request()
        let old = MovieDiscoveryResultFilter.filteredResults(response.results, request: request)
        #expect(old.count == 12)
        #expect(!old.contains { $0.id == 213 })
        let pool = MovieRecommendationPool(response, request: request)
        let rows = MovieRecommendationRanker(taste: nil, mode: .standard).external(pool)
        #expect(rows.count == 12)
        #expect(rows.first?.result.id == 213)
        #expect(rows.first?.testedSources.map(\.origin.position) == [13, 1])
        let points = try #require(rows.first?.score)
        #expect(abs(points - 16.0 / 11.0) < 1e-12)
    }

    @Test func hiddenDuplicatesAndTheCurrentFilmNeverConsumeOneOfTheTwelveSlots() throws {
        let hits = [11, 200, 201, 201] + Array(202..<214)
        let response = try MovieRecommendationFixture.response([hits.map { MovieDiscoveryOriginFixture.hit($0) }])
        let request = MovieDiscoveryOriginFixture.request()
        let raw = hits.map { MovieDiscoveryOriginFixture.hit($0) }
        let filtered = MovieDiscoveryResultFilter.filteredResults(
            raw, request: request, currentMovieID: 200, hiddenIDs: [201])
        #expect(filtered.map(\.id) == Array(202..<214))
        let pool = MovieRecommendationPool(response, request: request, hiddenIDs: [201], currentMovieID: 200)
        for mode in [MovieRecommendationMode.standard, .explore] {
            let rows = MovieRecommendationRanker(taste: nil, mode: mode).external(pool)
            #expect(rows.count == 12)
            #expect(Set(rows.map(\.result.id)) == Set(202..<214))
        }
        let original = MovieDiscoveryResultFilter.filteredResults(raw, request: request, currentMovieID: 200)
        #expect(original.map(\.id) == Array(201..<213))
        // A cards-only client has no public replacement pool. It must still
        // drop 201 without claiming any new origins or a different deadline.
        let now = MovieDiscoveryOriginFixture.now
        let legacy = MovieDiscoveryShelfValue(
            shelf: MovieDiscoveryShelf(kind: .personalizedRecommendations, results: original, lastUpdated: now),
            freshUntil: now, usableUntil: now)
        let reduced = legacy.ranked(for: request, input: nil, hiddenIDs: [201])
        #expect(reduced.shelf.results.map(\.id) == Array(202..<213))
        #expect(reduced.usableUntil == now)
        #expect(reduced.shelf.origins.isEmpty)
    }

    @Test func generalShelvesKeepFirstOccurrenceOrderAndIgnorePersonalInputs() throws {
        let raw = [result(id: 11, title: "Known ID"), result(id: 203, title: "New"),
                   result(id: 203, title: "Other"), result(id: 201, title: "Next"),
                   result(id: 202, title: "After limit")]
        let request = MovieDiscoveryOriginFixture.request(limit: 2)
        let old = MovieDiscoveryResultFilter.filteredResults(raw, request: request)
        let taste = try MovieRecommendationFixture.taste(.club)
        let ranker = MovieRecommendationRanker(taste: taste, mode: .explore)
        let kinds: [MovieDiscoveryShelfKind] = [.preferredProviders, .trending, .topRated, .nowPlaying, .popular]
        for kind in kinds {
            let response = MovieDiscoveryResponse(kind: kind, results: raw, generatedAt: MovieDiscoveryOriginFixture.now)
            let pool = MovieRecommendationPool(response, request: request, hiddenIDs: [203])
            let rows = ranker.external(pool)
            let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
                freshUntil: MovieDiscoveryOriginFixture.now, usableUntil: MovieDiscoveryOriginFixture.now)
            let publicValue = stored.value(for: request)
            #expect(publicValue.ranked(for: request, input: nil, hiddenIDs: [203]) == publicValue)
            #expect(rows.map(\.result) == old)
            #expect(rows.map(\.result.id) == [203, 201])
            #expect(rows.allSatisfy { $0.score == nil && $0.reasons == [.general] })
        }
    }

    private func result(id: Int, title: String) -> TMDbMovieResult {
        TMDbMovieResult(
            id: id,
            title: title,
            release_date: "2024-01-01",
            vote_average: 7.0,
            poster_path: nil
        )
    }
}
