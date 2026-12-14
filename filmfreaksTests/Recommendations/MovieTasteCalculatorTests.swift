import Foundation
import Testing
@testable import filmfreaks

struct MovieTasteCalculatorTests {
    private typealias Club = MovieTasteClubFixture

    @Test func personalBaselinesAndFilmEvidenceAreIndependentOfDisplayScores() throws {
        let history = Club.history
        let input = try Club.input(history)
        let result = MovieTasteCalculator.calculate(input, for: .club)
        #expect(result.version == 1)
        #expect(result.profiles[Club.strict.id]?.meanScore == 4)
        #expect(result.profiles[Club.generous.id]?.meanScore == 9)
        let lea = try #require(result.profiles[Club.frequent.id])
        #expect(lea.numericFilmCount == 6)
        #expect(lea.meanScore == 6)
        #expect(lea.aboveMean == [Club.id(11), Club.id(13), Club.id(15)])
        #expect(lea.belowMean == [Club.id(12), Club.id(14), Club.id(16)])
        #expect(lea.directSeeds == [Club.id(11), Club.id(15)])
        let first = try #require(lea.films[Club.id(11)])
        #expect(first.watchedDate == nil)
        #expect(first.deviation == 3)
        #expect(first.contribution.source == .fazit)
        #expect(first.contribution.value == 9)
        #expect(first.contribution.ratingID == Club.id(53))
        let fallback = try #require(lea.films[Club.id(14)])
        #expect(fallback.contribution.source == .criteria)
        #expect(fallback.contribution.criteria == [.action: 1, .music: 2])
        #expect(fallback.contribution.value == 5)
        #expect(fallback.deviation == -1)
        #expect(lea.criteria[.music]?.meanStars == 2.5)
        #expect(lea.criteria[.action]?.count == 2)
        #expect(lea.criteria[.action]?.meanStars == 2)
        #expect(lea.criteria[.suspense] == nil)
        let mira = try #require(result.profiles[Club.generous.id])
        #expect(mira.films[Club.id(12)]?.contribution.value == 10)
        #expect(mira.directSeeds == [Club.id(11)])
        #expect(history[1].groupAverage(for: .fazitAverage) == 2.5)
        #expect(history[1].groupAverage(for: .ratingAverage) == 10)
    }

    @Test func moreCriteriaDoNotCreateMoreContributionsOrDirectSeeds() throws {
        let lea = Club.frequent
        let marks: [RatingCriterion: Int] = [.music: 3, .action: 2, .emotion: 0]
        let input = try Club.input([
            Club.film(31, [Club.row(81, lea, nil, scores: marks)]),
            Club.film(32, [Club.row(82, lea, 5)], genre: 18)
        ])
        let result = MovieTasteCalculator.calculate(input, for: .member(lea.id))
        let profile = try #require(result.profiles[lea.id])
        let value = try #require(profile.films[Club.id(31)]?.contribution.value)
        let mean = try #require(profile.meanScore)
        #expect(abs(value - 25.0 / 3.0) < 1e-12)
        #expect(abs(mean - 20.0 / 3.0) < 1e-12)
        #expect(profile.numericFilmCount == 2)
        #expect(profile.directSeeds.isEmpty)
    }

    @Test func evidenceIsDampedPerMemberThenAveragedOnce() throws {
        let input = try Club.input(Club.history)
        let result = MovieTasteCalculator.calculate(input, for: .club)
        let action = MovieTasteFeature.genre(28)
        let lea = try #require(result.profiles[Club.frequent.id]?.affinities[action])
        #expect(lea.movieIDs == [Club.id(11), Club.id(13), Club.id(15)])
        #expect(lea.meanDeviation == 2)
        #expect(lea.dampedDeviation == 1)
        #expect(result.profiles[Club.strict.id]?.affinities[action]?.dampedDeviation == 0.5)
        #expect(result.profiles[Club.generous.id]?.affinities[action]?.dampedDeviation == -0.25)
        let club = try #require(result.features[action])
        let mean = try #require(club.mean)
        // (0.5 - 0.25 + 1) / 9 / 3. No weighting by the individual film counts.
        #expect(abs(mean - 5.0 / 108.0) < 1e-12)
        #expect(club.positiveCount == 2)
        #expect(club.negativeCount == 1)
        #expect(club.hasConflict)
        #expect(club.coverage == 0.75)
        #expect(result.membersWithNumbers == [Club.strict.id, Club.generous.id, Club.frequent.id])
        let noa = try #require(result.profiles[Club.quiet.id])
        #expect(noa.films.count == 1)
        #expect(noa.meanScore == nil)
        #expect(noa.films[Club.id(11)]?.contribution.source == .unscored)
        #expect(noa.affinities.isEmpty)
    }

    @Test func onlyCurrentRequestedMembersCountAndEmptyMeansEmpty() throws {
        let input = try Club.input(Club.history)
        let subset = MovieTasteCalculator.calculate(
            input, for: .subset([Club.strict.id, Club.generous.id, Club.id(99)])
        )
        let action = try #require(subset.features[.genre(28)])
        let mean = try #require(action.mean)
        #expect(abs(mean - 1.0 / 72.0) < 1e-12)
        #expect(action.audienceCount == 2)
        #expect(action.coverage == 1)
        let solo = MovieTasteCalculator.calculate(input, for: .member(Club.strict.id))
        #expect(solo.profiles.count == 1)
        #expect(solo.profiles[Club.strict.id] == subset.profiles[Club.strict.id])
        for audience in [MovieTasteAudience.subset([]), .member(Club.id(99)), .subset([Club.id(99)])] {
            let result = MovieTasteCalculator.calculate(input, for: audience)
            #expect(result.profiles.isEmpty)
            #expect(result.features.isEmpty)
            #expect(result.match([.genre(28)]).coverage == nil)
        }
    }
}
