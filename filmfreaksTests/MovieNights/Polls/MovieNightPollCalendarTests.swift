import Foundation
import Testing
@testable import filmfreaks

struct MovieNightPollCalendarTests {
    private typealias Day = MovieNightPollDay

    @Test func planningDayAtNewYearControlsMonthAndSelectionWithoutDeviceDates() throws {
        let clock = Date(timeIntervalSince1970: 1_798_759_800) // 31 December 2026, 23:30 UTC
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let today = Day(date: clock, zone: berlin)
        let local = Day(date: clock, zone: newYork)
        #expect(today.key == "2027-01-01")
        #expect(local.key == "2026-12-31")
        let january = MovieNightPollMonth(month: today, today: today, counts: [:])
        #expect(january.title == "Januar 2027")
        #expect(january.previous == Day(year: 2026, month: 12, day: 1))
        #expect(january.next == Day(year: 2027, month: 2, day: 1))
        #expect(january.days.allSatisfy { !$0.selected && !$0.isPast })
        #expect(january.days.filter(\.isToday).map(\.date) == [today])
        let december = MovieNightPollMonth(month: local, today: today, counts: [:])
        #expect(december.next == today)
        #expect(december.days.allSatisfy { $0.isPast })
    }

    @Test func mondayGridAndCompleteListShareAllDaysAndStableIDsEvenAcrossDST() throws {
        #expect(MovieNightPollMonth.weekdays == ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"])
        let cases = [(2027, 1, 31, 4), (2027, 2, 28, 0), (2027, 3, 31, 0),
                     (2027, 5, 31, 5), (2027, 10, 31, 4), (2028, 2, 29, 1)]
        for (year, month, length, offset) in cases {
            let last = Day(year: year, month: month, day: length)
            let first = Day(year: year, month: month, day: 1)
            let page = MovieNightPollMonth(month: last, today: first, counts: [last: 2])
            let slots = page.weeks.flatMap { $0 }
            #expect(page.weeks.allSatisfy { $0.count == 7 })
            #expect(slots.firstIndex { $0.day != nil } == offset)
            #expect(Set(slots.map(\.id)).count == slots.count)
            #expect(slots.compactMap(\.day).map(\.id) == page.days.map(\.id))
            let expected = (0..<length).map { Day(year: year, month: month, day: $0 + 1) }
            #expect(page.days.map(\.date) == expected)
            #expect(page.days.filter(\.selected).map(\.date) == [last])
            let next = try #require(page.next)
            #expect(next.day == 1)
            let following = MovieNightPollMonth(month: next, today: first, counts: [last: 2])
            #expect(following.previous == first)
            #expect(following.days.allSatisfy { !$0.selected })
            let revisited = MovieNightPollMonth(month: first, today: first, counts: [:])
            #expect(revisited.weeks.flatMap { $0 }.map(\.id) == slots.map(\.id))
        }
    }

    @Test func todayPastAndMultipleTimesHaveDistinctValuesAndActions() throws {
        let first = Day(year: 2027, month: 1, day: 8)
        let second = Day(year: 2027, month: 1, day: 15)
        let third = Day(year: 2027, month: 1, day: 22)
        let page = MovieNightPollMonth(month: third, today: first, counts: [first: 1, second: 2, third: 1])
        #expect(page.days.filter(\.isPast).count == 7)
        #expect(page.days.filter(\.selected).map(\.date) == [first, second, third])
        let today = try #require(page.days.first { $0.date == first })
        #expect(today.isToday && !today.isPast)
        #expect(today.label == "Freitag, 8. Januar 2027")
        #expect(today.shortLabel == "Fr, 8.1.")
        #expect(today.value == "Heute, Ausgewählt, 1 Zeit")
        #expect(today.hint == "Termin entfernen")
        let multiple = try #require(page.days.first { $0.date == second })
        #expect(multiple.value == "Ausgewählt, 2 Zeiten")
        #expect(multiple.hint.contains("verwalten"))
        let free = try #require(page.days.last)
        #expect(free.value == "Nicht ausgewählt")
        #expect(free.hint.contains("hinzufügen"))
    }
}
