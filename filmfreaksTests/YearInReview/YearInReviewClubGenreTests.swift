import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewClubGenreTests {
    private typealias Club = YearInReviewHistory
    private typealias Frequency = YearInReviewFrequency<Int>

    @Test func knownGenresIncludeTextAndCanBeCountedOnAMemberSlice() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let genres = report.genres
        #expect(genres.filmCount == 5)
        #expect(genres.coveredFilmCount == 4)
        #expect(genres.frequencies == [Frequency(id: 18, filmCount: 1), Frequency(id: 53, filmCount: 3)])
        #expect(genres.mostFrequent.examples == [Frequency(id: 53, filmCount: 3)])
        let ids = try #require(index.years[2026]?.byMember[Club.c.id])
        var subset = YearInReviewGenreCounter()
        for id in ids {
            let film = try #require(index.films[id])
            subset.record(film)
        }
        let personal = subset.summary()
        #expect(personal.filmCount == 3)
        #expect(personal.coveredFilmCount == 3)
        #expect(personal.frequencies == [Frequency(id: 18, filmCount: 1), Frequency(id: 53, filmCount: 2)])
    }

    @Test func independentArraysCannotSupplyALabelForAnUnknownID() throws {
        var several = Club.film(30, "Mehrere", Club.now)
        several.genreIds = [53, 53, 99999, 18, 0]
        several.genres = ["Action", "Horror"]
        var unknown = Club.film(31, "Unbekannt", Club.now, genre: "Thriller")
        unknown.genreIds = [99999]
        var fallback = Club.film(32, "Nur Namen", Club.now)
        fallback.genreIds = [-1, 0]
        fallback.genres = ["Comedy", " Komödie ", "drama", "Actionfilm"]
        let missing = Club.film(33, "Fehlt", Club.now)
        let names = Club.film(34, "Name", Club.now, genre: " THRILLER ")
        let source = try Club.source([several, unknown, fallback, missing, names])
        let report = try #require(YearInReviewClubCalculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026))
        let genres = report.genres
        #expect(genres.filmCount == 5)
        #expect(genres.coveredFilmCount == 3)
        #expect(genres.frequencies == [
            Frequency(id: 18, filmCount: 2), Frequency(id: 35, filmCount: 1), Frequency(id: 53, filmCount: 2)
        ])
        #expect(genres.mostFrequent.count == 2)
        #expect(genres.mostFrequent.examples.map(\.id) == [18, 53])
    }

    @Test func unknownAndMissingGenresHaveNoWinner() throws {
        var unknown = Club.film(30, "Unbekannt", Club.now, genre: "Drama")
        unknown.genreIds = [99999, 99999]
        let index = try Club.source([unknown, Club.film(31, "Leer", Club.now)]).index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        #expect(report.genres.filmCount == 2)
        #expect(report.genres.coveredFilmCount == 0)
        #expect(report.genres.frequencies.isEmpty)
        #expect(report.genres.mostFrequent.reason == .noKnownGenres)
    }
}
