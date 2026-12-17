import Foundation
import Testing
@testable import filmfreaks

struct MovieRecommendationScoringTests {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Fixture = MovieRecommendationFixture
    private typealias Club = MovieTasteClubFixture

    @Test func clubUsesOnlyReportedGenresAndSignedSeedEvidence() throws {
        #expect(MovieRecommendationFormula.version == 1)
        let response = try Fixture.response([[Source.hit(201, genres: [28, 28, -1, 999])],
                                             [Source.hit(202, genres: [18])]])
        let pool = MovieRecommendationPool(response, request: Source.request())
        let ranker = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        let rows = ranker.external(pool)
        #expect(rows.map(\.result.id) == [201, 202])
        let first = try #require(rows.first)
        let source = try #require(first.testedSources.first)
        let seed = try #require(source.signal)
        // Film 11 has member deviations +2, -1, +3. Text adds no vote.
        #expect(abs(seed.mean - 4.0 / 27.0) < 1e-12)
        #expect(abs(seed.strength - 1.0 / 18.0) < 1e-12)
        #expect(seed.support == 3)
        #expect(seed.audienceCount == 4)
        #expect(seed.coverage == 0.75)
        #expect(seed.positiveCount == 2)
        #expect(seed.negativeCount == 1)
        #expect(abs(source.points - 37.0 / 36.0) < 1e-12)
        let match = try #require(first.testedMatches.first)
        #expect(match.facts.map(\.feature) == [.genre(28)])
        #expect(match.signal.hasConflict)
        #expect(abs(match.signal.mean - 5.0 / 108.0) < 1e-12)
        #expect(abs(match.points - 1.0 / 192.0) < 1e-12)
        let positive = try #require(first.score)
        let negative = try #require(rows.last?.score)
        #expect(abs(positive - 595.0 / 576.0) < 1e-12)
        #expect(abs(negative - 557.0 / 576.0) < 1e-12)
        #expect(rows.last?.testedMatches.first?.facts.map(\.feature) == [.genre(18)])
    }

    @Test func audienceChangesOrderOnTheSamePoolWithoutReusingReasons() throws {
        let response = try Fixture.response([[Source.hit(201)], [Source.hit(202)]])
        let pool = MovieRecommendationPool(response, request: Source.request())
        func rows(_ audience: MovieTasteAudience) throws -> [MovieRankedDiscovery] {
            let taste = try Fixture.taste(audience)
            return MovieRecommendationRanker(taste: taste, mode: .standard).external(pool)
        }
        let strict = try rows(.member(Club.strict.id))
        let generous = try rows(.member(Club.generous.id))
        let pair = try rows(.subset([Club.strict.id, Club.frequent.id]))
        let quiet = try rows(.member(Club.quiet.id))
        let empty = try rows(.subset([]))
        #expect(strict.map(\.result.id) == [201, 202])
        #expect(generous.map(\.result.id) == [202, 201])
        #expect(quiet == empty)
        #expect(quiet.map(\.score) == [1, 1])
        #expect(quiet.first?.testedSources.first?.signal == nil)
        #expect(quiet.first?.testedSources.first?.origin.seedID == 11)
        #expect(strict.allSatisfy { $0.testedMatches.isEmpty })
        let one = try #require(strict.first?.score)
        let two = try #require(pair.first?.score)
        let other = try #require(generous.last?.score)
        #expect(abs(one - 19.0 / 18.0) < 1e-12)
        #expect(abs(two - 59.0 / 54.0) < 1e-12)
        #expect(abs(other - 35.0 / 36.0) < 1e-12)
    }

    @Test func similarWithOneHighVerdictSupportsOnlyTheSeed() throws {
        let input = try Club.input([Club.history[0]])
        let taste = MovieTasteCalculator.calculate(input, for: .member(Club.frequent.id))
        let response = try Fixture.response([[Source.hit(201, genres: [28])]], source: .similar)
        let pool = MovieRecommendationPool(response, request: Source.request())
        let ranked = MovieRecommendationRanker(taste: taste, mode: .explore).external(pool)
        let row = try #require(ranked.first)
        let source = try #require(row.testedSources.first)
        #expect(source.origin.source == .similar)
        #expect(source.origin.seedID == 11)
        #expect(abs(source.points - 37.0 / 36.0) < 1e-12)
        #expect(row.reasons == [.source(source)])
    }

    @Test func equalOpinionsReinforceButOppositionSurvivesAZeroMean() throws {
        let response = try Fixture.response([[Source.hit(201, genres: [28])]])
        let pool = MovieRecommendationPool(response, request: Source.request())
        func first(_ a: Int, _ b: Int, _ audience: MovieTasteAudience) throws -> MovieRankedDiscovery {
            let films = [
                Club.film(11, [Club.row(81, Club.strict, 9), Club.row(82, Club.generous, a)]),
                Club.film(12, [Club.row(83, Club.strict, 3), Club.row(84, Club.generous, b)], genre: 18)
            ]
            let input = try Club.input(films)
            let taste = MovieTasteCalculator.calculate(input, for: audience)
            let rows = MovieRecommendationRanker(taste: taste, mode: .standard).external(pool)
            return try #require(rows.first)
        }
        let one = try first(9, 3, .member(Club.strict.id))
        let pair = try first(9, 3, .club)
        let split = try first(3, 9, .club)
        let single = try #require(one.testedSources.first?.signal)
        let together = try #require(pair.testedSources.first?.signal)
        #expect(abs(single.strength - 1.0 / 6.0) < 1e-12)
        #expect(abs(together.strength - 2.0 / 9.0) < 1e-12)
        #expect(together.support == 2)
        #expect(split.score == 1)
        #expect(split.testedSources.first?.signal?.hasConflict == true)
        #expect(split.testedMatches.first?.signal.hasConflict == true)
        #expect(split.testedMatches.first?.points == 0)
    }

    @Test func preferenceAndPublicVoteCannotChangeRankOrReasons() throws {
        let request = Source.request()
        let other = MovieDiscoveryRequest(existingWatched: request.existingWatched, existingBacklog: [],
            localWatchedKeys: [], localBacklogKeys: [], regionCode: "US", preferredProviderIDs: [8, 9])
        let high = TMDbMovieResult(id: 202, title: "Beliebt", release_date: nil,
                                   vote_average: 10, poster_path: nil)
        let a = try Fixture.response([[Source.hit(201), Source.hit(202)]])
        let b = try Fixture.response([[Source.hit(201), high]])
        let ranker = MovieRecommendationRanker(taste: try Fixture.taste(.club), mode: .standard)
        let before = ranker.external(MovieRecommendationPool(a, request: request))
        let after = ranker.external(MovieRecommendationPool(b, request: other))
        #expect(after.map(\.result.id) == [201, 202])
        #expect(before.map(\.reasons) == after.map(\.reasons))
        #expect(before.map(\.score) == after.map(\.score))
    }
}
