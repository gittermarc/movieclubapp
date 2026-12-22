import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewCreditProjectionTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewCreditFixture

    @Test func septemberConnectsEachLeaderOnlyToContributedFilmsInThatRole() async throws {
        let fixture = try await Fixture()
        let report = fixture.result.snapshot.report
        let credits = fixture.result.credits
        #expect(report.filmCount == 4 && report.numericCount == 3)
        #expect(report.cast.coveredFilmCount == 4 && report.directors.coveredFilmCount == 2)
        #expect(report.filmIDs == [Club.id(12), Club.id(13)])
        #expect(credits.total(in: .cast) == 2 && credits.total(in: .directors) == 1)
        let cast = credits.people(in: .cast)
        try #require(cast.count == 2)
        #expect(cast[0].person == YearInReviewPerson(id: 66_001, name: "Liv Berg", filmCount: 3))
        #expect(cast[0].films.map(\.title) == ["Brücke", "Flut", "Nebel"])
        #expect(cast[1].person == YearInReviewPerson(id: 66_002, name: "Jonas Bell", filmCount: 3))
        #expect(cast[1].films.map(\.title) == ["Brücke", "Hafen", "Flut"])
        let ada = try #require(credits.people(in: .directors).first)
        #expect(ada.person == YearInReviewPerson(id: 66_003, name: "Ada Winter", filmCount: 2))
        #expect(ada.films.map(\.title) == ["Hafen", "Nebel"])
        #expect(ada.films.map(\.day) == [2, 20])
        #expect(fixture.index.films[Club.id(14)]?.contributions[Club.a.id]?.source == .unscored)
    }

    @Test func anotherMemberCannotUseTextOrCreditsThatBelongToAOnly() async throws {
        let fixture = try await Fixture(member: Club.b)
        let credits = fixture.result.credits
        let cast = credits.people(in: .cast)
        #expect(credits.total(in: .cast) == 1 && cast.map(\.person.id) == [66_002])
        #expect(cast.first?.films.map(\.title) == ["Brücke", "Hafen", "Flut"])
        #expect(credits.total(in: .directors) == 0 && credits.people(in: .directors).isEmpty)
    }

    @Test func unmodifiedHistoryAndPreviousYearDoNotGainInventedCredits() async throws {
        let base = try await Fixture(Club.watched)
        let past = try await Fixture(year: 2025)
        for result in [base.result, past.result] {
            #expect(result.credits.people(in: .cast).isEmpty && result.credits.total(in: .cast) == 0)
            #expect(result.credits.people(in: .directors).isEmpty && result.credits.total(in: .directors) == 0)
        }
    }

    @Test func onlyTextAndOneRoleStillAdmitANameFromTheNewestUsableCredit() async throws {
        var movies: [Movie] = []
        for key in UInt8(30)..<33 {
            let date = Club.instant("2026-03-10T1\(key - 30):00:00Z")
            var movie = Club.film(key, "Film \(key)", date, [Club.row(90 + key, Club.a, nil, comment: "Gesehen")])
            let name = ["Vorher", "  Heute ", " Keine Angabe "][Int(key) - 30]
            movie.directors = [CastMember(personId: 7, name: name)]
            movies.append(movie)
        }
        let fixture = try await Fixture(Array(movies.reversed()))
        #expect(fixture.result.snapshot.report.numericCount == 0)
        #expect(fixture.result.snapshot.report.filmIDs.isEmpty)
        #expect(fixture.result.credits.people(in: .cast).isEmpty)
        let director = try #require(fixture.result.credits.people(in: .directors).first)
        #expect(director.person.name == "Heute")
        #expect(director.films.map(\.id) == [Club.id(30), Club.id(31)])
    }

    @Test func neitherMissingDatesNorOtherGroupsNorFutureDaysCanSupplyAnAppearance() async throws {
        var movies = Fixture.movies
        let ada = CastMember(personId: 66_003, name: "Fremder Beleg")
        let dates: [Date?] = [nil, Club.now, Club.instant("2026-10-01T10:00:00Z")]
        for (index, date) in dates.enumerated() {
            let key = UInt8(index)
            var movie = Club.film(30 + key, "Nicht hier", date, [Club.row(90 + key, Club.a, 9)])
            if index == 1 { movie.groupId = "foreign" }
            movie.directors = [ada]
            movies.append(movie)
        }
        let reference = try await Fixture()
        let extended = try await Fixture(movies)
        #expect(extended.result.credits == reference.result.credits)
    }
}
