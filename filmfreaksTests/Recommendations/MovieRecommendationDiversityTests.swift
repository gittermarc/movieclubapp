import Testing
@testable import filmfreaks

struct MovieRecommendationDiversityTests {
    private typealias Fixture = MovieDiscoveryOriginFixture
    private typealias Change = (id: Int, source: Double, genre: Double)
    private let standard = MovieRecommendationRanker(taste: nil, mode: .standard)
    private let explore = MovieRecommendationRanker(taste: nil, mode: .explore)

    private func pool(_ a: [TMDbMovieResult], _ b: [TMDbMovieResult] = [],
                      _ c: [TMDbMovieResult] = []) throws -> MovieRecommendationPool {
        let request = Fixture.request()
        let response = try MovieRecommendationFixture.response([a, b, c])
        return MovieRecommendationPool(response, request: request)
    }

    private func changes(_ rows: [MovieRankedDiscovery]) -> [Change] {
        rows.flatMap { row in
            row.reasons.compactMap { reason -> Change? in
                guard case .diversity(let change) = reason else { return nil }
                return (row.result.id, change.sourceAdvantage, change.genreAdvantage)
            }
        }
    }

    @Test func onlyTheDisplacingGenreGetsADiversityReasonAndKeepsItsBaseScore() throws {
        let input = try pool([Fixture.hit(201, genres: [28]), Fixture.hit(202, genres: [28, 28, -1]),
                              Fixture.hit(203, genres: [18])])
        let normal = standard.external(input)
        let varied = explore.external(input)
        // 10/11 − 10/12 lies between 0.04/2 and 0.18/2.
        #expect(normal.map(\.result.id) == [201, 202, 203])
        #expect(changes(normal).isEmpty)
        #expect(varied.map(\.result.id) == [201, 203, 202])
        #expect(changes(varied).map { $0.id } == [203])
        let move = try #require(changes(varied).first)
        #expect(move.source == 0)
        #expect(abs(move.genre - 0.09) < 1e-12)
        let promoted = try #require(varied.first { $0.result.id == 203 })
        let last = try #require(promoted.reasons.last)
        guard case .diversity(let proof) = last else {
            Issue.record("Expected a displaced repetition")
            return
        }
        #expect(proof.repeatedSeedIDs.isEmpty)
        #expect(proof.repeatedGenreIDs == [28])
        let score = try #require(promoted.score)
        #expect(abs(score - 10.0 / 12.0) < 1e-12)
        #expect(explore.external(input) == varied)
    }

    @Test func originalSourcePositionsDecideEvenWhenNoGenresAreKnown() throws {
        let input = try pool([Fixture.hit(201), Fixture.hit(202)],
                             [Fixture.hit(12), Fixture.hit(12), Fixture.hit(203)])
        let varied = explore.external(input)
        #expect(standard.external(input).map(\.result.id) == [201, 202, 203])
        #expect(varied.map(\.result.id) == [201, 203, 202])
        let move = try #require(changes(varied).first)
        #expect(move.id == 203)
        #expect(abs(move.source - 0.13) < 1e-12)
        #expect(move.genre == 0)
    }

    @Test func standardAlsoBreaksCloseRepeatsWithoutDroppingTheOtherFilm() throws {
        let a = Array(repeating: Fixture.hit(201), count: 9) + [Fixture.hit(202)]
        let b = Array(repeating: Fixture.hit(12), count: 10) + [Fixture.hit(203)]
        let input = try pool(a, b)
        let rows = standard.external(input)
        // At positions 10 and 11 the gap is 10/19 − 10/20, below 0.06/2.
        #expect(rows.map(\.result.id) == [201, 203, 202])
        let move = try #require(changes(rows).first)
        #expect(move.id == 203)
        #expect(abs(move.source - 0.03) < 1e-12)
    }

    @Test func oneUnusedSourceSufficesForAnOverlappingHit() throws {
        let x = Fixture.hit(201)
        let y = Fixture.hit(202)
        let z = Fixture.hit(203)
        let input = try pool([x, y, y, z], [x, y], [z])
        // Y has 20/11 points from two represented sources. Z has 1 + 10/13
        // and still represents a fresh source despite sharing the first one.
        let varied = explore.external(input)
        #expect(standard.external(input).map(\.result.id) == [201, 202, 203])
        #expect(varied.map(\.result.id) == [201, 203, 202])
        let move = try #require(changes(varied).first)
        #expect(move.id == 203)
        #expect(abs(move.source - 0.13) < 1e-12)
    }

    @Test func emptyHomogeneousAndIncompletePoolsNeedNoForcedChange() throws {
        let empty = try pool([])
        let same = try pool([201, 202, 203].map { Fixture.hit($0, genres: [28]) })
        let missing = try pool([Fixture.hit(201, genres: [28]), Fixture.hit(202),
                                Fixture.hit(203, genres: [18])])
        for ranker in [standard, explore] {
            #expect(ranker.external(empty).isEmpty)
            for input in [same, missing] {
                let rows = ranker.external(input)
                #expect(rows.map(\.result.id) == [201, 202, 203])
                #expect(changes(rows).isEmpty)
            }
        }
    }

    @Test func hiddenFirstFilmCannotUseUpAGenreSlot() throws {
        let hits = [Fixture.hit(201, genres: [28]), Fixture.hit(202, genres: [28]),
                    Fixture.hit(203, genres: [18])]
        let response = try MovieRecommendationFixture.response([hits])
        let request = Fixture.request(limit: 2)
        let all = MovieRecommendationPool(response, request: request)
        let hidden = MovieRecommendationPool(response, request: request, hiddenIDs: [201])
        #expect(explore.external(all).map(\.result.id) == [201, 203])
        let rows = explore.external(hidden)
        #expect(rows.map(\.result.id) == [202, 203])
        #expect(rows.first?.testedSources.first?.origin.position == 2)
        #expect(changes(rows).isEmpty)
    }
}
