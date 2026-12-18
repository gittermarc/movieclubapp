import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewClubCalculatorTests {
    private typealias Club = YearInReviewHistory
    private typealias Calculator = YearInReviewClubCalculator

    @Test func annualAndMonthlyTotalsWeightIndividualNumbersOnce() async throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let result = await Task.detached {
            YearInReviewClubCalculator.calculate(index: index, year: 2026)
        }.value
        let report = try #require(result)
        #expect(report.ruleVersion == 1)
        #expect(report.scope == index.scope)
        #expect(report.libraryRevision == 7)
        #expect(report.period == .selected)
        #expect(report.year == 2026)
        #expect(report.range.lowerBound == Club.instant("2026-01-01T00:00:00Z"))
        #expect(report.range.upperBound == Club.instant("2026-10-01T00:00:00Z"))
        #expect(report.undatedClubFilmCount == 1)
        #expect(report.memberCount == 3)
        #expect(report.totals == YearInReviewTotals(
            filmCount: 5, filmsWithContributions: 4, contributionCount: 10,
            numericCount: 8, activeMemberCount: 3, scoreSum: 69))
        #expect(report.totals.average == 8.625)
        #expect(report.months.map(\.month) == Array(1..<13))
        let january = try #require(report.months.first?.totals)
        #expect(january == YearInReviewTotals(
            filmCount: 1, filmsWithContributions: 1, contributionCount: 3,
            numericCount: 2, activeMemberCount: 3, scoreSum: 18))
        #expect(january.average == 9)
        let march = try #require(report.months.first { $0.month == 3 }?.totals)
        #expect(march == YearInReviewTotals(
            filmCount: 3, filmsWithContributions: 3, contributionCount: 7,
            numericCount: 6, activeMemberCount: 3, scoreSum: 51))
        #expect(march.average == 8.5)
        let august = try #require(report.months.first { $0.month == 8 })
        #expect(august.phase == .past)
        #expect(august.totals?.filmCount == 1)
        #expect(august.totals?.activeMemberCount == 0)
        #expect(august.totals?.average == nil)
        let september = try #require(report.months.first { $0.month == 9 })
        #expect(september.phase == .current)
        #expect(september.totals?.filmCount == 0)
        #expect(september.totals?.average == nil)
        for month in report.months.suffix(3) {
            #expect(month.phase == .upcoming)
            #expect(month.totals == nil)
        }
        #expect(report.busiestMonths.examples == [YearInReviewFrequency(id: 3, filmCount: 3)])
        #expect(report.mostContributions.examples == [YearInReviewFrequency(id: Club.a.id, filmCount: 4)])
    }

    @Test func previousWindowUsesItsOwnCutoffAndFullYearIncludesDecember() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let previous = try #require(Calculator.calculate(index: index, year: 2026, period: .previous))
        #expect(previous.period == .previous)
        #expect(previous.year == 2025)
        #expect(previous.range.upperBound == Club.instant("2025-10-01T00:00:00Z"))
        #expect(previous.totals == YearInReviewTotals(
            filmCount: 3, filmsWithContributions: 3, contributionCount: 6,
            numericCount: 6, activeMemberCount: 2, scoreSum: 42))
        #expect(previous.totals.average == 7)
        #expect(previous.bestRated.examples.map(\.filmID) == [Club.id(21), Club.id(22), Club.id(23)])
        #expect(previous.mostDivisive.examples.map(\.filmID) == [Club.id(21), Club.id(23)])
        #expect(previous.months.first { $0.month == 9 }?.totals?.filmCount == 1)
        for month in previous.months.suffix(3) {
            #expect(month.phase == .outsideComparison)
            #expect(month.totals == nil)
        }
        let full = try #require(Calculator.calculate(index: index, year: 2025))
        #expect(full.range.upperBound == Club.instant("2026-01-01T00:00:00Z"))
        #expect(full.totals.filmCount == 4)
        #expect(full.totals.numericCount == 7)
        #expect(full.totals.scoreSum == 47)
        #expect(full.totals.average == 47.0 / 7.0)
        #expect(full.months.last?.totals?.average == 5)
        #expect(full.months.allSatisfy { $0.phase == .past })
        #expect(full.undatedClubFilmCount == 1)
    }

    @Test func gapIsUnavailableButAnEmptyComparisonIsValid() throws {
        let older = Club.film(30, "Alt", Club.instant("2023-12-01T12:00:00Z"))
        let index = try Club.source([older] + Club.watched).index(calendar: Club.calendar)
        #expect(Calculator.calculate(index: index, year: 2024) == nil)
        #expect(Calculator.calculate(index: index, year: 2027) == nil)
        let empty = try #require(Calculator.calculate(index: index, year: 2025, period: .previous))
        #expect(empty.year == 2024)
        #expect(empty.months.last?.totals?.filmCount == 0)
        #expect(empty.totals.filmCount == 0)
        #expect(empty.totals.average == nil)
        #expect(empty.busiestMonths.count == 0)
        #expect(empty.busiestMonths.reason == .noFilms)
        #expect(empty.mostContributions.reason == .noFilms)
        #expect(empty.bestRated.reason == .noFilms)
        #expect(empty.mostDivisive.reason == .noFilms)
        #expect(empty.genres.mostFrequent.reason == .noFilms)
    }

    @Test func unratedFilmsLeadAndTomorrowNeverCounts() throws {
        let films = [
            Club.film(30, "Heute", Club.now),
            Club.film(31, "Später", Club.instant("2026-09-30T23:59:59Z")),
            Club.film(32, "Morgen", Club.instant("2026-10-01T00:00:00Z")),
            Club.film(33, "Gestern", Club.instant("2026-08-31T23:59:59Z"))
        ]
        let index = try Club.source(films).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026))
        #expect(report.totals.filmCount == 3)
        #expect(report.undatedClubFilmCount == 0)
        #expect(report.busiestMonths.examples == [YearInReviewFrequency(id: 9, filmCount: 2)])
        #expect(report.mostContributions.reason == .noContributions)
        #expect(report.bestRated.reason == .noContributions)
        #expect(report.mostDivisive.reason == .noContributions)
    }

    @Test func localMonthAndYearComeFromTheSameFrozenCalendar() throws {
        let instant = Club.instant("2025-12-31T23:30:00Z")
        let source = try Club.source([Club.film(30, "Wechsel", instant)])
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let west = source.index(calendar: YearInReviewCalendar(now: instant, timeZone: utc))
        let east = source.index(calendar: YearInReviewCalendar(now: instant, timeZone: zone))
        let december = try #require(Calculator.calculate(index: west, year: 2025))
        let january = try #require(Calculator.calculate(index: east, year: 2026))
        #expect(december.months.last?.phase == .current)
        #expect(december.months.last?.totals?.filmCount == 1)
        #expect(january.months.first?.phase == .current)
        #expect(january.months.first?.totals?.filmCount == 1)
        #expect(january.months.last?.phase == .upcoming)
    }
}
