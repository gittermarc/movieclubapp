import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewFilmCalendarBoundaryTests {
    private typealias Club = YearInReviewHistory
    private typealias Projection = YearInReviewFilmCalendar

    @Test func januarySummerTimeAndTheLastMinuteOfTodayUseTheFrozenZone() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let local = YearInReviewCalendar(now: Club.now, timeZone: berlin, locale: Locale(identifier: "th_TH"))
        let boundary = Club.instant("2025-12-31T23:30:00Z")
        let summer = Club.instant("2026-03-31T22:00:00Z")
        let tonight = Club.instant("2026-09-30T21:59:59Z")
        let tomorrow = Club.instant("2026-09-30T22:00:00Z")
        #expect(local.day(of: nil, year: 2026, month: 9) == nil)
        #expect(local.day(of: boundary, year: 2025, month: 12) == nil)
        #expect(local.day(of: boundary, year: 2026, month: 1) == 1)
        #expect(local.day(of: summer, year: 2026, month: 3) == nil)
        #expect(local.day(of: tomorrow, year: 2026, month: 10) == nil)
        let rows = [Club.film(30, "Winter", boundary), Club.film(31, "Sommer", summer),
                    Club.film(32, "Später heute", tonight), Club.film(33, "Morgen", tomorrow)]
        let source = try Club.source(rows)
        let german = try projected(index: source.index(calendar: local))
        #expect(german.months == [1, 4, 9] && german.opening.map(\.day) == [1, 1, 30])
        #expect(german.opening.map(\.id) == [Club.id(30), Club.id(31), Club.id(32)])
        let utc = try projected(index: source.index(calendar: Club.calendar))
        #expect(utc.months == [3, 9] && utc.opening.map(\.day) == [31, 30, 30])
        #expect(utc.opening.map(\.id) == [Club.id(31), Club.id(32), Club.id(33)])
    }

    @Test func allTwelveLeadersRemainReachableEvenWithThreeReportExamples() throws {
        let text = Club.row(95, Club.a, nil, comment: "Gemerkt")
        var rows: [Movie] = []
        for month in 1..<13 {
            let iso = String(format: "2025-%02d-12T12:00:00Z", month)
            let film = Club.film(UInt8(month + 40), String(month), Club.instant(iso), [text])
            rows.append(film)
        }
        let index = try Club.source(rows).index(calendar: Club.calendar)
        let report = try #require(YearInReviewPersonalCalculator.calculate(index: index, year: 2025,
                                                                           memberID: Club.a.id))
        #expect(report.numericCount == 0 && report.busiestMonths.count == 12)
        #expect(report.busiestMonths.examples.count == 3)
        let result = Projection.make(index: index, personal: report, checkpoint: {})
        let calendar = try #require(result)
        #expect(calendar.months == Array(1..<13))
        #expect(calendar.leaders == calendar.months)
        #expect(calendar.opening.map(\.month) == [1, 4, 7, 9, 12])
        for month in calendar.months {
            #expect(calendar.films(in: month).map(\.title) == [String(month)])
        }
    }

    @Test func aLargeMonthKeepsEveryFilmButOnlyFiveOpeningSlotsAndCancelsDuringOrdering() throws {
        let date = Club.instant("2026-02-02T12:00:00Z")
        let ids = (0..<5000).map { number -> UUID in
            let high = UInt8(number / 256)
            let low = UInt8(number % 256)
            return UUID(uuid: (0x59, 0x45, 0x41, 0x52, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, high, low))
        }
        let rows = ids.reversed().map { id in
            var film = Club.film(37, "Doppelgänger", date)
            film.id = id
            return film
        }
        let index = try Club.source(rows).index(calendar: Club.calendar)
        let calendar = try projected(index: index)
        #expect(calendar.months == [2] && calendar.leaders == [2])
        let ordered = calendar.films(in: 2)
        #expect(ordered.count == 5000 && ordered.map(\.id) == ids)
        let positions = [0, 1250, 2500, 3749, 4999]
        let selected = positions.map { ids[$0] }
        #expect(calendar.opening.map(\.id) == selected)

        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        var steps = 0
        do {
            _ = try Projection.make(index: index, club: report) {
                steps += 1
                if steps == 5100 { throw CancellationError() }
            }
            Issue.record("Die Sortierung muss vor der Übergabe des Kalenders abbrechen.")
        } catch is CancellationError {
            #expect(steps == 5100)
        }
    }

    private func projected(index: YearInReviewIndex) throws -> Projection {
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let calendar = Projection.make(index: index, club: report, checkpoint: {})
        return try #require(calendar)
    }
}
