import Foundation
import Testing
@testable import filmfreaks

struct MovieDiscoveryOriginValidationTests {
    private typealias Fixture = MovieDiscoveryOriginFixture
    private typealias Origin = MovieDiscoveryOrigin

    private func delivered(_ evidence: [Origin]) -> MovieDiscoveryShelfValue {
        let response = MovieDiscoveryResponse(kind: Fixture.kind,
            results: [Fixture.hit(201), Fixture.hit(202)], generatedAt: Fixture.now,
            seedIDs: [11, 12, 13], origins: evidence)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: Fixture.now.addingTimeInterval(60), usableUntil: Fixture.now.addingTimeInterval(120))
        return stored.value(for: Fixture.request())
    }

    @Test func evidenceMayRepeatButCannotReversePublicOrderOrMixEndpoints() {
        let a = Origin(movieID: 201, seedID: 11, source: .recommendations, position: 1)
        let b = Origin(movieID: 202, seedID: 11, source: .recommendations, position: 2)
        let again = Origin(movieID: 201, seedID: 11, source: .recommendations, position: 3)
        let overlap = Origin(movieID: 201, seedID: 12, source: .recommendations, position: 1)
        let valid = delivered([again, overlap, b, a])
        #expect(valid.shelf.origins == [a, b, overlap])
        #expect(valid.shelf.seedTitle == nil)

        let conflict = Origin(movieID: 202, seedID: 11, source: .recommendations, position: 1)
        let far = Origin(movieID: 201, seedID: 12, source: .recommendations, position: 80)
        let mixed = Origin(movieID: 202, seedID: 11, source: .similar, position: 2)
        let wrong = Origin(movieID: 201, seedID: 12, source: .similar, position: 1)
        let other = Origin(movieID: 202, seedID: 12, source: .similar, position: 2)
        for proof in [[a], [again, b], [a, conflict], [a, b, far], [a, mixed], [wrong, other]] {
            let value = delivered(proof)
            #expect(value.shelf.results.map(\.id) == [201, 202])
            #expect(value.shelf.origins.isEmpty)
            #expect(value.unfilteredResponse?.origins == nil)
            #expect(value.shelf.seedTitle == nil)
        }
    }

    @Test func inconsistentEmptyPageNeverAuthorizesSimilarOrAConfirmedEmptyResult() {
        for (page, pages, total) in [(2, 1, 0), (1, 2, 0), (1, -1, 0), (1, 1, 7)] {
            var collected = MovieDiscoveryRecommendationPages()
            let reply = TMDbSearchResponse(page: page, results: [], total_pages: pages, total_results: total)
            collected.append(reply, seed: 11, source: .recommendations)
            #expect(collected.incomplete)
            #expect(!collected.needsSimilar)
            #expect(throws: TMDbError.self) {
                try collected.response(seedIDs: [11], at: Fixture.now)
            }
        }
    }

    @Test func rawLimitTruncatesOnlyTheCrossingPage() throws {
        var collected = MovieDiscoveryRecommendationPages()
        let first = Array(repeating: Fixture.hit(201), count: 79)
        let second = [Fixture.hit(202), Fixture.hit(203)]
        collected.append(TMDbSearchResponse(page: 1, results: first, total_pages: 1, total_results: 79),
                         seed: 11, source: .recommendations)
        #expect(collected.hasBudget)
        collected.append(TMDbSearchResponse(page: 1, results: second, total_pages: 1, total_results: 2),
                         seed: 12, source: .recommendations)
        #expect(!collected.hasBudget)
        let pool = try collected.response(seedIDs: [11, 12, 13], at: Fixture.now)
        #expect(pool.results.map(\.id) == [201, 202])
        #expect(pool.origins?.map(\.seedID) == [11, 12])
    }
}
