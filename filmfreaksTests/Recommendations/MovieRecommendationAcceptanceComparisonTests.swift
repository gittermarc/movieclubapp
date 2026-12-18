import Testing
@testable import filmfreaks

/// Same two slots and raw pages for all three lists in the acceptance report.
struct MovieRecommendationAcceptanceComparisonTests {
    @Test func firstOccurrencesIndependentSourcesAndClubAreThreeDifferentLists() throws {
        typealias Fixture = MovieRecommendationFixture
        let request = MovieDiscoveryOriginFixture.request(limit: 2)
        let raw = try Fixture.response(Fixture.pages)
        let original = MovieDiscoveryResultFilter.filteredResults(raw.results, request: request)
        #expect(original.map(\.id) == [201, 202])

        let pool = MovieRecommendationPool(raw, request: request)
        let neutral = MovieRecommendationRanker(taste: nil, mode: .standard).external(pool)
        #expect(neutral.map(\.result.id) == [202, 204])
        for item in neutral {
            let score = try #require(item.score)
            #expect(abs(score - 21.0 / 11.0) < 1e-12)
        }

        let club = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        let ranked = club.external(pool)
        #expect(ranked.map(\.result.id) == [204, 202])
        let w = try #require(ranked.first)
        let y = try #require(ranked.last)
        #expect(w.testedSources.map(\.origin.seedID) == [12, 13])
        #expect(w.testedSources.map(\.origin.position) == [2, 1])
        #expect(y.testedSources.map(\.origin.seedID) == [11, 12])
        #expect(y.testedSources.map(\.origin.position) == [2, 1])
        #expect(y.result.poster_path == "/first")
        #expect(w.testedMatches.isEmpty && y.testedMatches.isEmpty)
        // 11 and 13 contribute a factor of 37/36, 12 contributes 35/36.
        // W = (350 + 407)/396. Y = (370 + 385)/396, with no second vote at A4.
        let wScore = try #require(w.score)
        let yScore = try #require(y.score)
        #expect(abs(wScore - 757.0 / 396.0) < 1e-12)
        #expect(abs(yScore - 755.0 / 396.0) < 1e-12)
        #expect(w.testedSources.last?.signal?.support == 1)
        #expect(y.testedSources.first?.signal?.hasConflict == true)
    }
}
