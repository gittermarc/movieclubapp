import Foundation
import Testing
@testable import filmfreaks

struct MovieTasteFeatureTests {
    private typealias Club = MovieTasteClubFixture

    @Test func onlyIdentifiableFeaturesCountOncePerFilmAndRole() throws {
        var film = Club.history[0]
        film.genreIds = [-1, 0, 28, 28]
        film.genres = ["Komödie"]
        film.keywordIds = [0, -8, 201, 202, 202]
        film.keywords = ["Anderer Name"]
        film.cast = [-42, 0, 41, 41, 42, 43, 44, 45, 46, 47].map {
            CastMember(personId: $0, name: "Person")
        }
        film.directors = [41, 41, -7, 0].map { CastMember(personId: $0, name: "Regie") }
        let expected: Set<MovieTasteFeature> = [
            .genre(28), .keyword(201), .keyword(202), .director(41),
            .cast(41), .cast(42), .cast(43), .cast(44), .cast(45)
        ]
        let input = try Club.input([film, Club.history[1]])
        #expect(input.films[film.id]?.features == expected)
        let result = MovieTasteCalculator.calculate(input, for: .member(Club.strict.id))
        let jan = try #require(result.profiles[Club.strict.id])
        for feature in expected {
            #expect(jan.affinities[feature]?.movieIDs == [film.id])
            #expect(jan.affinities[feature]?.dampedDeviation == 0.5)
        }
    }

    @Test func exactGenreFallbackRequiresAbsenceOfPositiveIDs() {
        var film = Club.film(30, [])
        film.genreIds = [-1, 0]
        film.genres = ["  COMEDY ", "Komo\u{308}die", "Actionfilm", "Science-Fiction", "Drama"]
        film.keywords = ["Action"]
        #expect(MovieTasteFeature.extract(from: film) == [.genre(35), .genre(18)])
        film.genreIds = [999]
        #expect(MovieTasteFeature.extract(from: film) == [.genre(999)])
        film.genres = nil
        film.genreIds = nil
        #expect(MovieTasteFeature.extract(from: film).isEmpty)
    }

    @Test func correlatedHitsAndLongCreditsDoNotMultiplyOneMembersVote() throws {
        let input = try Club.input(Club.history)
        let result = MovieTasteCalculator.calculate(input, for: .club)
        let single = result.match([.director(41)])
        let many = result.match([.director(41), .keyword(700), .keyword(701), .cast(41), .cast(42)])
        #expect(single == many)
        let mixed = result.match([.genre(28), .keyword(700), .keyword(701)])
        let lea = try #require(mixed.values[Club.frequent.id])
        // One genre (+1) and a single keyword role (+0.75) get equal weight.
        #expect(abs(lea - 7.0 / 72.0) < 1e-12)
        let noData = result.match([])
        #expect(noData.mean == nil)
        #expect(noData.coverage == 0)
        #expect(!noData.hasConflict)
        #expect(result.match([.keyword(999)]).values.isEmpty)
    }

    @Test func oneNumericFilmAllowsOnlyDirectFazitAndFlatHistoryIsNeutral() throws {
        let jan = Club.strict
        let film = Club.film(20, [Club.row(70, jan, 8)])
        let text = Club.film(21, [Club.row(71, jan, nil, comment: "Text")])
        let input = try Club.input([film, text])
        let one = MovieTasteCalculator.calculate(input, for: .member(jan.id))
        let profile = try #require(one.profiles[jan.id])
        #expect(profile.meanScore == 8)
        #expect(profile.numericFilmCount == 1)
        #expect(profile.directSeeds == [film.id])
        #expect(profile.aboveMean.isEmpty)
        #expect(profile.affinities.isEmpty)
        #expect(one.match([.genre(28)]).mean == nil)
        let same = Club.film(22, [Club.row(72, jan, 8)])
        let flatInput = try Club.input([film, same])
        let flat = MovieTasteCalculator.calculate(flatInput, for: .member(jan.id))
        let neutral = flat.match([.genre(28)])
        #expect(neutral.mean == 0)
        #expect(neutral.coverage == 1)
        #expect(neutral.positiveCount == 0)
        #expect(neutral.negativeCount == 0)
    }

    @Test func equallyStrongOpposingSignalsRemainDifferentFromMissingEvidence() throws {
        let a = Club.strict
        let b = Club.generous
        let input = try Club.input([
            Club.film(31, [Club.row(81, a, 6), Club.row(82, b, 7)]),
            Club.film(32, [Club.row(83, a, 4), Club.row(84, b, 9)], genre: 18)
        ])
        let result = MovieTasteCalculator.calculate(input, for: .subset([a.id, b.id]))
        let mixed = result.match([.genre(28)])
        #expect(mixed.mean == 0)
        #expect(mixed.coverage == 1)
        #expect(mixed.hasConflict)
        let absent = result.match([.genre(35)])
        #expect(absent.mean == nil)
        #expect(absent.coverage == 0)
        #expect(!absent.hasConflict)
    }
}
