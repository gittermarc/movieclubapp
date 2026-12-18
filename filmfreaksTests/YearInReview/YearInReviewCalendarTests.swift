import Foundation
import Testing
@testable import filmfreaks

nonisolated struct YearInReviewCalendarTests {
    private let utc = TimeZone(secondsFromGMT: 0)!
    private let berlin = TimeZone(identifier: "Europe/Berlin")!

    @Test func sameInstantCanBelongToDifferentYears() throws {
        let boundary = instant("2025-12-31T23:00:00Z")
        let earlier = instant("2025-12-31T22:59:59Z")
        let universal = YearInReviewCalendar(now: boundary, timeZone: utc)
        let local = YearInReviewCalendar(now: boundary, timeZone: berlin, locale: Locale(identifier: "th_TH"))
        #expect(universal.currentYear == 2025)
        #expect(local.currentYear == 2026)
        #expect(universal.placement(of: boundary) == .dated(year: 2025, month: 12))
        #expect(local.placement(of: earlier) == .dated(year: 2025, month: 12))
        #expect(local.placement(of: boundary) == .dated(year: 2026, month: 1))
        #expect(universal.placement(of: instant("2026-01-01T00:00:00Z")) == .future)

        let last = try #require(universal.periods(for: 2025))
        #expect(last.selected.lowerBound == instant("2025-01-01T00:00:00Z"))
        #expect(last.selected.upperBound == instant("2026-01-01T00:00:00Z"))
        #expect(last.previous.upperBound == last.selected.lowerBound)
        let first = try #require(local.periods(for: 2026))
        #expect(first.selected.lowerBound == boundary)
        #expect(first.selected.upperBound == instant("2026-01-01T23:00:00Z"))
        #expect(first.previous.lowerBound == instant("2024-12-31T23:00:00Z"))
        #expect(first.previous.upperBound == instant("2025-01-01T23:00:00Z"))
    }

    @Test func laterTodayCountsButTomorrowAndUnknownStaySeparate() throws {
        let clock = YearInReviewCalendar(now: instant("2026-09-30T12:00:00Z"), timeZone: utc)
        let later = instant("2026-09-30T23:59:59Z")
        let tomorrow = instant("2026-10-01T00:00:00Z")
        #expect(clock.placement(of: nil) == .undated)
        #expect(clock.placement(of: later) == .dated(year: 2026, month: 9))
        #expect(clock.placement(of: tomorrow) == .future)
        #expect(clock.periods(for: 2027) == nil)
        let periods = try #require(clock.periods(for: 2026))
        #expect(periods.selected.contains(instant("2026-01-01T00:00:00Z")))
        #expect(periods.selected.contains(later))
        #expect(!periods.selected.contains(tomorrow))
        #expect(periods.previous.contains(instant("2025-09-30T23:59:59Z")))
        #expect(!periods.previous.contains(instant("2025-10-01T00:00:00Z")))
    }

    @Test func closedYearsCoverBothFullLocalYears() throws {
        let clock = YearInReviewCalendar(now: instant("2026-01-01T01:00:00Z"), timeZone: berlin)
        let periods = try #require(clock.periods(for: 2025))
        #expect(periods.previous.lowerBound == instant("2023-12-31T23:00:00Z"))
        #expect(periods.previous.contains(instant("2024-02-29T12:00:00Z")))
        #expect(periods.previous.upperBound == instant("2024-12-31T23:00:00Z"))
        #expect(periods.selected.lowerBound == periods.previous.upperBound)
        #expect(periods.selected.upperBound == instant("2025-12-31T23:00:00Z"))
    }

    @Test func leapDayClampsToFebruary28InThePreviousYear() throws {
        let clock = YearInReviewCalendar(now: instant("2024-02-29T12:00:00Z"), timeZone: utc)
        let periods = try #require(clock.periods(for: 2024))
        #expect(periods.selected.upperBound == instant("2024-03-01T00:00:00Z"))
        #expect(periods.previous.upperBound == instant("2023-03-01T00:00:00Z"))
    }

    @Test func february28DoesNotIncludeThePriorLeapDay() throws {
        let clock = YearInReviewCalendar(now: instant("2025-02-28T12:00:00Z"), timeZone: utc)
        let periods = try #require(clock.periods(for: 2025))
        #expect(periods.selected.upperBound == instant("2025-03-01T00:00:00Z"))
        #expect(periods.previous.upperBound == instant("2024-02-29T00:00:00Z"))
    }

    @Test func berlinDayEndsAtLocalMidnightAcrossBothClockChanges() throws {
        let spring = YearInReviewCalendar(now: instant("2026-03-28T23:00:00Z"), timeZone: berlin)
        let shortDay = try #require(spring.periods(for: 2026))
        #expect(shortDay.selected.upperBound == instant("2026-03-29T22:00:00Z"))
        #expect(shortDay.previous.upperBound == instant("2025-03-29T23:00:00Z"))
        #expect(spring.placement(of: instant("2026-03-29T22:00:00Z")) == .future)

        let autumn = YearInReviewCalendar(now: instant("2026-10-24T22:00:00Z"), timeZone: berlin)
        let longDay = try #require(autumn.periods(for: 2026))
        #expect(longDay.selected.upperBound == instant("2026-10-25T23:00:00Z"))
        #expect(longDay.previous.upperBound == instant("2025-10-25T22:00:00Z"))
        #expect(autumn.placement(of: instant("2026-10-25T22:59:59Z")) == .dated(year: 2026, month: 10))
    }

    private func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }
}
