import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewComparisonPeriodTests {
    private typealias Club = YearInReviewHistory
    private let utc = TimeZone(secondsFromGMT: 0)!
    private let berlin = TimeZone(identifier: "Europe/Berlin")!

    private func comparison(_ films: [Movie], at now: String, zone: TimeZone,
                            year: Int? = nil) throws -> YearInReviewComparison {
        let calendar = YearInReviewCalendar(now: Club.instant(now), timeZone: zone, locale: Locale(identifier: "de_DE"))
        let index = try Club.source(films).index(calendar: calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: year ?? calendar.currentYear))
        return try #require(YearInReviewComparisonCalculator.calculate(index: index, club: report))
    }

    @Test func septemberIncludesTheLastSecondOfThePriorCutoffButDecemberRequiresAFullYear() throws {
        let films = Club.watched + [Club.film(30, "Vorjahr", Club.instant("2024-12-31T23:59:59Z"))]
        let current = try comparison(films, at: "2026-09-30T12:00:00Z", zone: utc)
        #expect(current.isCurrentYear)
        #expect(current.selected.range.lowerBound == Club.instant("2026-01-01T00:00:00Z"))
        #expect(current.selected.range.upperBound == Club.instant("2026-10-01T00:00:00Z"))
        #expect(current.previous.range.lowerBound == Club.instant("2025-01-01T00:00:00Z"))
        #expect(current.previous.range.upperBound == Club.instant("2025-10-01T00:00:00Z"))
        #expect(current.selected.lastMonth == 9 && current.selected.lastDay == 30)
        #expect(current.previous.lastMonth == 9 && current.previous.lastDay == 30)
        #expect(current.previous.filmCount == 3)
        #expect(current.previous.scoreSum == 42)

        let past = try comparison(films, at: "2026-09-30T12:00:00Z", zone: utc, year: 2025)
        #expect(!past.isCurrentYear)
        #expect(past.selected.lastMonth == 12 && past.selected.lastDay == 31)
        #expect(past.previous.lastMonth == 12 && past.previous.lastDay == 31)
        #expect(past.selected.filmCount == 4)
        #expect(past.selected.scoreSum == 47)
        #expect(past.previous.year == 2024)
        #expect(past.previous.filmCount == 1)
        #expect(past.previous.average == nil)
        #expect(past.filmDifference == 3)
    }

    @Test func noReferenceSkipsNeitherAcrossAGapNorIntoLaterMonths() throws {
        let films = [
            Club.film(30, "Jetzt", Club.now, [Club.row(31, Club.a, 9)]),
            Club.film(32, "Später", Club.instant("2025-10-01T00:00:00Z"), [Club.row(33, Club.a, 8)]),
            Club.film(34, "Älter", Club.instant("2023-02-01T12:00:00Z"), [Club.row(35, Club.a, 7)])
        ]
        for year in [2026, 2025] {
            let comparison = try self.comparison(films, at: "2026-09-30T12:00:00Z", zone: utc, year: year)
            #expect(comparison.previous.year == year - 1)
            #expect(comparison.selected.filmCount == 1)
            #expect(comparison.previous.filmCount == 0)
            #expect(comparison.previous.average == nil)
            #expect(comparison.filmDifference == nil)
            #expect(comparison.averageDifference == nil)
            #expect(!comparison.canCompareGenres)
        }
    }

    @Test func theEmptyCurrentYearStillHasTheAdjacentReference() throws {
        let comparison = try self.comparison(Club.watched, at: "2027-09-30T12:00:00Z", zone: utc)
        #expect(comparison.selected.filmCount == 0)
        #expect(comparison.selected.average == nil)
        #expect(comparison.previous.filmCount == 5)
        #expect(comparison.previous.average == 8.625)
        #expect(comparison.filmDifference == -5)
        #expect(comparison.averageDifference == nil)
    }

    @Test func leapDayClampsToFebruary28ButFebruary28NeverBorrowsALeapDay() throws {
        let films = [
            Club.film(30, "Ende Februar", Club.instant("2023-02-28T23:59:59Z")),
            Club.film(31, "März", Club.instant("2023-03-01T00:00:00Z")),
            Club.film(32, "Schalttag", Club.instant("2024-02-29T23:59:59Z"))
        ]
        let leap = try comparison(films, at: "2024-02-29T00:00:00Z", zone: utc)
        #expect(leap.leapDayAdjusted)
        #expect(leap.selected.lastMonth == 2 && leap.selected.lastDay == 29)
        #expect(leap.previous.lastMonth == 2 && leap.previous.lastDay == 28)
        #expect(leap.selected.filmCount == 1)
        #expect(leap.previous.filmCount == 1)
        let common = try comparison(films, at: "2025-02-28T12:00:00Z", zone: utc)
        #expect(!common.leapDayAdjusted)
        #expect(common.previous.lastMonth == 2 && common.previous.lastDay == 28)
        #expect(common.previous.filmCount == 0)
    }

    @Test func aLocalMidnightChangesBothSamplesWhileUTCStillHasTheOldYear() throws {
        let midnight = "2025-12-31T23:00:00Z"
        let films = [
            Club.film(30, "Alt", Club.instant("2025-01-01T22:59:59Z")),
            Club.film(31, "Spät", Club.instant("2025-01-01T23:00:00Z")),
            Club.film(32, "Neu", Club.instant(midnight))
        ]
        let before = try comparison(films, at: "2025-12-31T22:59:59Z", zone: berlin)
        #expect(before.selected.filmCount == 2)
        let local = try comparison(films, at: midnight, zone: berlin)
        #expect(local.selected.year == 2026)
        #expect(local.selected.lastMonth == 1 && local.selected.lastDay == 1)
        #expect(local.previous.lastMonth == 1 && local.previous.lastDay == 1)
        #expect(local.selected.filmCount == 1)
        #expect(local.previous.filmCount == 1)
        #expect(local.previous.range.upperBound == Club.instant("2025-01-01T23:00:00Z"))
        let universal = try comparison(films, at: midnight, zone: utc)
        #expect(universal.selected.year == 2025)
        #expect(universal.selected.filmCount == 3)
        #expect(universal.previous.filmCount == 0)
        #expect(universal.selected.lastMonth == 12 && universal.selected.lastDay == 31)
    }
}
