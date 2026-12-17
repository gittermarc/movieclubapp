import Foundation
import Testing
@testable import filmfreaks

struct MovieDiscoveryOriginValidationTests {
    private typealias Fixture = MovieDiscoveryOriginFixture
    private typealias Origin = MovieDiscoveryOrigin
    private typealias Variant = MovieDiscoveryTitleVariant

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

    @Test func repeatedTitlesOnOneAndSeveralPagesSurviveWithoutExtraOrigins() throws {
        func repeatHit(_ title: String, date: String? = nil) -> TMDbMovieResult {
            TMDbMovieResult(id: 201, title: title, release_date: date, vote_average: 7,
                            poster_path: "/other.jpg", genre_ids: [18])
        }
        let a = [Fixture.hit(201, genres: [28], poster: "/first.jpg"),
                 repeatHit("Alternative"), repeatHit("ALTERNATIVE"), repeatHit("  "),
                 repeatHit("KANDIDAT 201", date: "2023-12-30")]
        let b = [Fixture.hit(202), repeatHit("Kandidat 201", date: "2024-01-02"), repeatHit("Alternative")]
        var pages = MovieDiscoveryRecommendationPages()
        for (seed, page) in [(11, a), (12, b)] {
            pages.append(TMDbSearchResponse(page: 1, results: page, total_pages: 1, total_results: page.count),
                         seed: seed, source: .recommendations)
        }
        let response = try pages.response(seedIDs: [11, 12, 13], at: Fixture.now)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: Fixture.now.addingTimeInterval(60), usableUntil: Fixture.now.addingTimeInterval(120))
        let value = stored.value(for: Fixture.request(limit: 1))
        let pool = try #require(value.unfilteredResponse)
        #expect(pool.results.map(\.id) == [201, 202])
        #expect(value.shelf.results.map(\.title) == ["Kandidat 201"])
        #expect(pool.results.first?.poster_path == "/first.jpg")
        #expect(pool.results.first?.genre_ids == nil)
        #expect(pool.origins?.count == 3)
        #expect(value.shelf.origins.map(\.position) == [1, 2])
        #expect(pool.titleVariants == [
            Variant(movieID: 201, title: "Alternative", releaseDate: nil),
            Variant(movieID: 201, title: "Kandidat 201", releaseDate: "2024-01-02")
        ])
        #expect(pool.titleVariants?.map(\.key) == ["alternative|n/a", "kandidat 201|2024"])
    }

    @Test func onlyPlausibleVariantsOfReturnedFilmsAreRetained() {
        let valid = Variant(movieID: 201, title: "Alternative", releaseDate: nil)
        let origin = Origin(movieID: 201, seedID: 11, source: .similar, position: 1)
        func response(_ variants: [Variant]) -> MovieDiscoveryResponse {
            MovieDiscoveryResponse(kind: Fixture.kind, results: [Fixture.hit(201)], generatedAt: Fixture.now,
                seedIDs: [11], origins: [origin], titleVariants: variants)
        }
        let pool = response([Variant(movieID: -1, title: "Andere", releaseDate: nil),
                             Variant(movieID: 202, title: "Fremd", releaseDate: nil),
                             Variant(movieID: 201, title: "  ", releaseDate: nil), valid, valid])
        #expect(pool.validated(for: [11]).titleVariants == [valid])
        #expect(pool.validated(for: [12]).origins == nil)
        #expect(pool.validated(for: [12]).seedIDs == nil)
        #expect(pool.validated(for: [12]).titleVariants == [valid])
        #expect(response(Array(repeating: valid, count: 80)).titleVariants == nil)
    }

    @Test func legacyProvenanceAndMalformedOptionalVariantsRemainReadable() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let proof = #","seedIDs":[42],"origins":[{"movieID":70,"seedID":42,"source":"recommendations","position":1}]"#
        for extra in ["", #","titleVariants":[{"movieID":70}]"#] {
            _ = try disk.writeLegacy(negative: false, extra: proof + extra)
            let value = try await disk.cachedValue(disk.request(title: "Private current"))
            let pool = try #require(value.unfilteredResponse)
            #expect(pool.results.map(\.id) == [70])
            #expect(pool.titleVariants == nil)
            #expect(pool.origins?.map(\.seedID) == [42])
            #expect(value.shelf.seedTitle == "Private current")
        }
    }

    @Test func publicVariantsSurviveCacheRelaunchWithoutLocalTitles() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let request = disk.request(title: "Private first")
        let writer = disk.service { _, _ in
            let other = TMDbMovieResult(id: 201, title: "Andere Fassung", release_date: nil,
                                        vote_average: 6, poster_path: nil)
            return TMDbSearchResponse(page: 1, results: [Fixture.hit(201), other], total_pages: 1, total_results: 2)
        }
        let load = await writer.loadShelves(request: request, kinds: [Fixture.kind], forceRefresh: true)
        #expect(load.shelves.first?.seedTitle == "Private first")
        let json = try disk.payloadJSON(for: request)
        #expect(json.contains("titleVariants"))
        #expect(!json.contains("Private"))
        let reloaded = try await disk.cachedValue(disk.request(title: "Private second"))
        #expect(reloaded.shelf.seedTitle == "Private second")
        #expect(reloaded.unfilteredResponse?.titleVariants == [
            Variant(movieID: 201, title: "Andere Fassung", releaseDate: nil)
        ])
    }
}
