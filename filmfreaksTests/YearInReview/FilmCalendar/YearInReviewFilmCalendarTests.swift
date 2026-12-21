import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewFilmCalendarTests {
    private typealias Club = YearInReviewHistory
    private typealias Projection = YearInReviewFilmCalendar

    @Test func bothJobsUseTheSelectedSliceIncludingTextAndUnratedFilms() async throws {
        let source = try Club.source()
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: Club.now, timeZone: utc, locale: Locale(identifier: "de_DE"))
        let job = YearInReviewJob(source: source, moment: moment, cached: nil, explicitYear: nil,
                                  fallbackFromYear: nil, work: .local)
        let current = await job.run()
        let club = try #require(current)
        let calendar = club.filmCalendar
        let report = club.snapshot.report
        #expect(report.totals.filmCount == 5 && report.totals.contributionCount == 10)
        #expect(report.totals.activeMemberCount == 3 && club.snapshot.comparison?.previous.filmCount == 3)
        #expect(calendar.months == [1, 3, 8] && calendar.leaders == [3])
        #expect(calendar.opening.map(\.title) == ["Brücke", "Hafen", "Flut", "Nebel", "Licht"])
        #expect(calendar.films(in: 1).map(\.day) == [17])
        #expect(calendar.films(in: 3).map(\.day) == [2, 9, 20])
        #expect(calendar.films(in: 8).map(\.day) == [3])
        #expect(calendar.films(in: 9).isEmpty && calendar.films(in: 12).isEmpty)
        #expect(club.snapshot.filmTitles[Club.id(15)] == nil)

        let personalJob = YearInReviewPersonalJob(index: club.index, directory: club.directory, year: 2026,
                                                  memberID: Club.a.id, activationID: Club.id(74),
                                                  generation: Club.id(75), work: .local)
        let own = await personalJob.runWithCalendar()
        let mine = try #require(own)
        #expect(mine.snapshot.report.filmCount == 4 && mine.snapshot.report.numericCount == 3)
        #expect(mine.filmCalendar.opening.map(\.title) == ["Brücke", "Hafen", "Flut", "Nebel"])
        #expect(mine.filmCalendar.months == [1, 3] && mine.filmCalendar.leaders == [3])
        #expect(mine.filmCalendar.films(in: 3).map(\.title) == ["Hafen", "Flut", "Nebel"])
        #expect(mine.filmCalendar.films(in: 8).isEmpty)
        #expect(mine.snapshot.filmTitles[Club.id(14)] == nil)

        let earlierJob = YearInReviewJob(source: source, moment: moment, cached: club.index, explicitYear: 2025,
                                         fallbackFromYear: nil, work: .local)
        let past = await earlierJob.run()
        let historical = try #require(past)
        #expect(historical.filmCalendar.opening.map(\.title) == ["Deich", "Sand", "Strand", "Eis"])
        #expect(historical.filmCalendar.films(in: 12).first?.day == 31)
        #expect(historical.filmCalendar.leaders == [2, 5, 9, 12])
        #expect(historical.snapshot.report.busiestMonths.examples.count == 3)
        let previous = try #require(YearInReviewClubCalculator.calculate(index: club.index, year: 2026,
                                                                         period: .previous))
        let denied = Projection.make(index: club.index, club: previous, checkpoint: {})
        #expect(previous.totals.filmCount == 3 && denied == nil)
    }

    @Test func unselectedDatesAndForeignIDsCannotFillTheMontage() throws {
        let at = Club.instant("2026-03-04T15:00:00Z")
        var foreign = Club.film(44, "Fremd", at)
        foreign.groupId = "anderer-club"
        let duplicate = Club.film(45, "Doppelt", at)
        let pending = Club.film(46, "Merkliste", at)
        let rows = [Club.film(41, "   ", at), Club.film(42, "Ohne Datum", nil),
                    Club.film(43, "Zukunft", Club.instant("2026-10-01T00:00:00Z")),
                    foreign, duplicate, duplicate, pending]
        let index = try Club.source(rows, backlog: [pending]).index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let admitted = Projection.make(index: index, club: report, checkpoint: {})
        let club = try #require(admitted)
        #expect(club.months == [3] && club.leaders == [3])
        #expect(club.opening.map(\.id) == [Club.id(41)])
        #expect(club.opening.first?.title == "Film ohne Titel")
        let empty = try #require(YearInReviewPersonalCalculator.calculate(index: index, year: 2026,
                                                                          memberID: Club.a.id))
        let personal = Projection.make(index: index, personal: empty, checkpoint: {})
        let noContributions = try #require(personal)
        #expect(noContributions.months.isEmpty && noContributions.leaders.isEmpty)
        #expect(noContributions.opening.isEmpty && noContributions.films(in: 3).isEmpty)
        let other = try Club.source([], groupID: "anderer-club").index(calendar: Club.calendar)
        let wrongClub = Projection.make(index: other, club: report, checkpoint: {})
        let wrongProfile = Projection.make(index: other, personal: empty, checkpoint: {})
        #expect(wrongClub == nil && wrongProfile == nil)
    }

    @Test func equalLocalDaysUseUUIDInsteadOfTimestampOrSourceOrder() throws {
        let late = Club.instant("2026-03-02T18:00:00Z")
        let early = Club.instant("2026-03-02T02:00:00Z")
        let first = Club.film(34, "Gleicher Titel", late)
        let second = Club.film(35, "Gleicher Titel", early)
        let yesterday = Club.film(36, "Noch ein Film", Club.instant("2026-03-01T23:59:59Z"))
        for rows in [[first, second, yesterday], [yesterday, second, first]] {
            let index = try Club.source(rows).index(calendar: Club.calendar)
            let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
            let projection = Projection.make(index: index, club: report, checkpoint: {})
            let calendar = try #require(projection)
            #expect(calendar.films(in: 3).map(\.day) == [1, 2, 2])
            #expect(calendar.opening.map(\.id) == [Club.id(36), Club.id(34), Club.id(35)])
            #expect(calendar.opening.map(\.title) == ["Noch ein Film", "Gleicher Titel", "Gleicher Titel"])
        }
    }
}
