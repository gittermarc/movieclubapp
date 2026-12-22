import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalCreditTests {
    private typealias Club = YearInReviewHistory
    private typealias Person = YearInReviewPerson

    private func report(_ films: [Movie]) throws -> YearInReviewPersonalReport {
        let index = try Club.source(films).index(calendar: Club.calendar)
        return try #require(YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: Club.a.id))
    }

    private func credits(_ films: [Movie], report: YearInReviewPersonalReport) throws -> YearInReviewCredits {
        let index = try Club.source(films).index(calendar: Club.calendar)
        let dates = YearInReviewFilmCalendar.make(index: index, personal: report, checkpoint: {})
        let calendar = try #require(dates)
        let credits = YearInReviewCredits.make(index: index, report: report, calendar: calendar, checkpoint: {})
        return try #require(credits)
    }

    @Test func fullCastAndDirectorsAreCountedSeparatelyOnContributedFilms() throws {
        let old = CastMember(personId: 99, name: "Früher")
        let current = CastMember(personId: 99, name: "  Heute\n")
        let invalid = [
            CastMember(personId: -7, name: "Legacy"), CastMember(personId: 0, name: "Fehler"),
            CastMember(personId: 99, name: " \n"), CastMember(personId: 80, name: "\t"),
            CastMember(personId: 81, name: " — "), CastMember(personId: 82, name: " Unbekannt "),
            CastMember(personId: 83, name: "N/A"), CastMember(personId: 84, name: "unknown")
        ]
        let firstFive = (1..<6).map { CastMember(personId: $0, name: "Nebenrolle \($0)") }
        var first = Club.film(30, "Erster", Club.instant("2026-01-11T12:00:00Z"), [Club.row(80, Club.a, 9)])
        first.cast = firstFive + [old, old] + invalid
        first.directors = [old, old] + invalid
        var second = Club.film(31, "Text", Club.instant("2026-04-04T12:00:00Z"),
                               [Club.row(81, Club.a, nil, comment: "Gesehen")])
        second.cast = invalid + [current, current]
        second.directors = [current] + invalid
        var third = Club.film(32, "Regie", Club.instant("2026-02-02T12:00:00Z"), [Club.row(82, Club.a, 6)])
        third.cast = invalid
        third.directors = [old]
        var missing = Club.film(33, "Ohne Namen", Club.now, [Club.row(83, Club.a, 7)])
        missing.cast = invalid
        missing.directors = invalid
        var outside = Club.film(34, "Nur B", Club.now, [Club.row(84, Club.b, 8)])
        outside.cast = [CastMember(personId: 99, name: "Kein eigener Beitrag")]
        outside.directors = outside.cast

        let films = [outside, third, second, first, missing]
        let result = try report(films)
        let reversed = try report(Array(films.reversed()))
        #expect(result == reversed)
        #expect(result.filmCount == 4)
        #expect(result.numericCount == 3)
        #expect(result.cast.filmCount == 4)
        #expect(result.directors.filmCount == 4)
        #expect(result.cast.coveredFilmCount == 2)
        #expect(result.directors.coveredFilmCount == 3)
        #expect(result.cast.mostFrequent.examples == [Person(id: 99, name: "Heute", filmCount: 2)])
        #expect(result.directors.mostFrequent.examples == [Person(id: 99, name: "Heute", filmCount: 3)])
        let evidence = try credits(films, report: result)
        let actor = try #require(evidence.people(in: .cast).first)
        let director = try #require(evidence.people(in: .directors).first)
        #expect(actor.person.id == 99 && director.person.id == 99)
        #expect(actor.person.name == "Heute" && director.person.name == "Heute")
        #expect(actor.films.map(\.id) == [first.id, second.id])
        #expect(director.films.map(\.id) == [first.id, third.id, second.id])
    }

    @Test func differentIDsKeepTheirCountsEvenWhenTheyShareANameAndADate() throws {
        let people = [7, 9, 8, 6].map { CastMember(personId: $0, name: "Sam") }
        var first = Club.film(30, "Z", Club.now, [Club.row(80, Club.a, 5)])
        first.cast = people
        var other = Club.film(31, "A", Club.now, [Club.row(81, Club.a, 5)])
        other.cast = [CastMember(personId: 6, name: "Variante")] + people
        let result = try report([other, first])
        let reversed = try report([first, other])
        #expect(result == reversed)
        #expect(result.cast.coveredFilmCount == 2)
        #expect(result.cast.mostFrequent.count == 4)
        #expect(result.cast.mostFrequent.examples == [
            Person(id: 6, name: "Sam", filmCount: 2), Person(id: 7, name: "Sam", filmCount: 2),
            Person(id: 8, name: "Sam", filmCount: 2)
        ])
        let evidence = try credits([other, first], report: result)
        #expect(evidence.total(in: .cast) == 4 && evidence.total(in: .directors) == 0)
        #expect(evidence.people(in: .cast).map(\.person) == result.cast.mostFrequent.examples)
        for credit in evidence.people(in: .cast) {
            #expect(credit.films.map(\.id) == [first.id, other.id])
        }
    }

    @Test func oneFilmInEachRoleAndDuplicatesWithinThatFilmNeverQualify() throws {
        let person = CastMember(personId: 8, name: "Taylor")
        var cast = Club.film(30, "Besetzung", Club.now, [Club.row(80, Club.a, 5)])
        cast.cast = [person, person]
        var director = Club.film(31, "Regie", Club.now, [Club.row(81, Club.a, 7)])
        director.directors = [person, person]
        let result = try report([cast, director])
        for role in [result.cast, result.directors] {
            #expect(role.coveredFilmCount == 1)
            #expect(role.filmCount == 2)
            #expect(role.mostFrequent.count == 0)
            #expect(role.mostFrequent.examples.isEmpty)
        }
        let evidence = try credits([cast, director], report: result)
        #expect(evidence.people(in: .cast).isEmpty && evidence.people(in: .directors).isEmpty)
    }

    @Test func genreCoverageUsesOnlyPersonalFilmsAndOnlyPermittedNameFallbacks() throws {
        var ids = Club.film(30, "IDs", Club.now, [Club.row(80, Club.a, 8)], genre: "Action")
        ids.genreIds = [53, 53, 18, 99_999]
        var name = Club.film(31, "Text", Club.now,
                             [Club.row(81, Club.a, nil, comment: "Text")], genre: "THRILLER")
        name.genreIds = [0, -1]
        var unknown = Club.film(32, "Unbekannt", Club.now, [Club.row(82, Club.a, 6)], genre: "Drama")
        unknown.genreIds = [99_999]
        let outside = Club.film(33, "Nur B", Club.now, [Club.row(83, Club.b, 10)], genre: "Action")
        let missing = Club.film(34, "Fehlt", Club.now, [Club.row(84, Club.a, 6)])
        let genres = try report([ids, name, unknown, outside, missing]).genres
        #expect(genres.filmCount == 4)
        #expect(genres.coveredFilmCount == 2)
        #expect(genres.frequencies == [
            YearInReviewFrequency(id: 18, filmCount: 1), YearInReviewFrequency(id: 53, filmCount: 2)
        ])
        #expect(genres.mostFrequent.examples == [YearInReviewFrequency(id: 53, filmCount: 2)])
    }
}
