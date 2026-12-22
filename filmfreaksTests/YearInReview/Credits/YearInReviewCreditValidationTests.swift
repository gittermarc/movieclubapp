import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewCreditValidationTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewCreditFixture
    private typealias Credits = YearInReviewCredits

    @Test func aReportedFourthLeaderRequiresEnoughOtherCreditsEvenWhenTheThreeExamplesStillMatch() async throws {
        let people = (1..<5).map { CastMember(personId: $0, name: "Team \($0)") }
        var movies = Array(Club.watched.prefix(2))
        movies[0].cast = people
        movies[1].cast = people
        let original = try await Fixture(movies)
        try #require(original.result.credits.total(in: .cast) == 4)
        movies[0].cast = Array(people.prefix(3))
        let index = try Club.source(movies).index(calendar: Club.calendar)
        let mixed = Credits.make(index: index, report: original.result.snapshot.report,
                                 calendar: original.result.filmCalendar, checkpoint: {})
        #expect(mixed == nil)
    }

    @Test func changedCoverageCountOrNameCannotBePublishedWithAnOldReport() async throws {
        let fixture = try await Fixture()
        var extra = Fixture.movies
        extra[0].directors = [CastMember(personId: 77, name: "Gast")]
        var missing = Fixture.movies
        missing[2].cast = [CastMember(personId: 66_001, name: "Liv Berg")]
        var replaced = Fixture.movies
        replaced[3].directors = [CastMember(personId: 66_003, name: "Neuer Name")]
        for movies in [extra, missing, replaced] {
            let index = try Club.source(movies).index(calendar: Club.calendar)
            let mixed = Credits.make(index: index, report: fixture.result.snapshot.report,
                                     calendar: fixture.result.filmCalendar, checkpoint: {})
            #expect(mixed == nil)
        }
    }

    @Test func calendarAndReportMustMatchMemberRevisionScopeYearAndCutoff() async throws {
        let original = try await Fixture()
        let previous = try await Fixture(year: 2025)
        let peer = try await Fixture(member: Club.b)
        let report = original.result.snapshot.report
        for calendar in [previous.result.filmCalendar, peer.result.filmCalendar] {
            let mixed = Credits.make(index: original.index, report: report, calendar: calendar, checkpoint: {})
            #expect(mixed == nil)
        }
        let next = YearInReviewCalendar(now: Club.instant("2026-10-01T10:00:00Z"),
                                       timeZone: TimeZone(secondsFromGMT: 0)!)
        let changed = YearInReviewSource(scope: report.scope, memberGroupID: Club.group, libraryRevision: 8,
                                         watched: Fixture.movies, backlog: [], members: Club.members)
        let newer = try #require(changed)
        let tomorrow = try Club.source(Fixture.movies).index(calendar: next)
        let other = try Club.source(Fixture.movies, groupID: "different").index(calendar: Club.calendar)
        for index in [newer.index(calendar: Club.calendar), tomorrow, other] {
            let mixed = Credits.make(index: index, report: report, calendar: original.result.filmCalendar,
                                     checkpoint: {})
            #expect(mixed == nil)
        }
    }

    @Test func aCancelledCollectionNeverReturnsTheFirstPersonsFilms() async throws {
        let fixture = try await Fixture()
        var checks = 0
        do {
            _ = try Credits.make(index: fixture.index, report: fixture.result.snapshot.report,
                                 calendar: fixture.result.filmCalendar) {
                checks += 1
                if checks == 4 { throw CancellationError() }
            }
            Issue.record("Abgebrochene Projektion hat Personenbelege geliefert.")
        } catch is CancellationError {
            #expect(checks == 4)
        }
    }

    @Test func creditsLeaveAllCardChoicesAndTextIdenticalToTheOriginalHistory() async throws {
        let original = try YearInReviewCardFixture()
        let enriched = try YearInReviewCardFixture(Fixture.movies)
        let fixture = try await Fixture()
        #expect(fixture.result.credits.total(in: .cast) == 2 && fixture.result.credits.total(in: .directors) == 1)
        let editor = YearInReviewCardProjector.editor(club: enriched.club, personal: fixture.result.snapshot)
        let mine = try #require(editor)
        let ownBaseline = try original.ownEditor()
        let club = try enriched.clubEditor()
        let clubBaseline = try original.clubEditor()
        for (actual, baseline) in [(mine, ownBaseline), (club, clubBaseline)] {
            #expect(actual == baseline)
            for mask in 0..<15 {
                var test = actual
                var reference = baseline
                for option in YearInReviewCardOption.allCases {
                    test.set(option, enabled: false)
                    reference.set(option, enabled: false)
                }
                for (index, option) in YearInReviewCardOption.allCases.enumerated() where mask & (1 << index) != 0 {
                    test.set(option, enabled: true)
                    reference.set(option, enabled: true)
                }
                #expect(test.content == reference.content)
                let text = YearInReviewCardText.plainText(for: test.content)
                #expect(text == YearInReviewCardText.plainText(for: reference.content))
                for item in ["Liv Berg", "Jonas Bell", "Ada Winter", "66001", "66002", "66003", "Nebel", "Hafen"] {
                    #expect(!text.contains(item))
                }
            }
        }
    }
}
