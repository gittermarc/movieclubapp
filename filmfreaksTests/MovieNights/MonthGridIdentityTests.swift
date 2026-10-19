import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MonthGridIdentityTests {
    @Test func daysAndBothKindsOfBlankSlotsKeepIdentityAcrossMonthReevaluations() throws {
        let calendar = makeCalendar("UTC", firstWeekday: 2)
        let start = date(2026, 9, 1, calendar)
        let first = MonthGridBuilder(calendar: calendar).buildMonth(for: start)
        let next = MonthGridBuilder(calendar: calendar).buildMonth(for: date(2026, 9, 23, calendar))
        #expect(first == next)
        #expect(first.count == 35)
        #expect(Set(first.map(\.id)).count == first.count)
        #expect(first.first?.date == nil && first.last?.date == nil)
        #expect(first.compactMap(\.date).map { calendar.component(.day, from: $0) } == Array(1...30))
        for (slot, item) in first.enumerated() {
            if case .blank(let month, let index) = item.id {
                #expect(month == start && index == slot && item.date == nil)
            } else if let day = item.date {
                #expect(item.id == .day(day))
            }
        }
        let december = MonthGridBuilder(calendar: calendar).buildMonth(for: date(2026, 12, 1, calendar))
        #expect(first.first?.id != december.first?.id)
        #expect(first.last?.id != december.last?.id)
    }

    @Test(arguments: ["UTC", "Europe/Berlin", "America/New_York"], [1, 2])
    func weekdayOrderAndCalendarDayArithmeticSurviveDST(zone: String, firstWeekday: Int) throws {
        let calendar = makeCalendar(zone, firstWeekday: firstWeekday)
        let month = date(2026, 3, 1, calendar)
        let items = MonthGridBuilder(calendar: calendar).buildMonth(for: month)
        let dates = items.compactMap(\.date)
        #expect(dates.count == 31 && items.count % 7 == 0)
        #expect(Set(items.map(\.id)).count == items.count)
        let firstSlot = try #require(items.firstIndex(where: { $0.date != nil }))
        #expect(firstSlot == (calendar.component(.weekday, from: month) - firstWeekday + 7) % 7)
        for pair in zip(dates, dates.dropFirst()) {
            #expect(calendar.date(byAdding: .day, value: 1, to: pair.0) == pair.1)
        }
        if zone != "UTC" {
            #expect(zip(dates, dates.dropFirst()).contains { $0.1.timeIntervalSince($0.0) == 23 * 3_600 })
        }
    }

    @Test func agendaUsesExactlyTheExistingSnapshotAndAddsAnEmptySelectedDay() throws {
        let calendar = makeCalendar("Europe/Berlin", firstWeekday: 2)
        let anchor = date(2026, 3, 1, calendar)
        let chosen = date(2026, 3, 12, calendar)
        let events = [event(date(2026, 3, 4, calendar)), event(date(2026, 3, 4, calendar)),
            event(date(2026, 3, 20, calendar)), event(date(2026, 3, 22, calendar), status: .cancelled),
            event(date(2026, 4, 1, calendar))]
        let snapshot = MovieNightCalendarSnapshotBuilder.build(events: events,
            monthAnchor: anchor, selectedDay: chosen, calendar: calendar)
        let presentation = MovieNightCalendarMonthPresentation(monthAnchor: anchor,
            events: snapshot.eventsInMonth, calendar: calendar)
        let agenda = presentation.agendaDays(selectedDay: chosen)
        #expect(agenda.compactMap(\.date).map { calendar.component(.day, from: $0) } == [4, 12, 20])
        #expect(Set(presentation.eventsByDay.values.flatMap { $0 }.map(\.id)) == Set(snapshot.eventsInMonth.map(\.id)))
        #expect(presentation.events(on: chosen) == snapshot.eventsForSelectedDay)
        #expect(presentation.events(on: date(2026, 3, 4, calendar)).map(\.id) == Array(events.prefix(2)).map(\.id))
        let changed = MovieNightCalendarMonthPresentation(monthAnchor: anchor,
            events: Array(snapshot.eventsInMonth.dropFirst()), calendar: calendar)
        #expect(changed.items.map(\.id) == presentation.items.map(\.id))
        #expect(presentation.agendaDays(selectedDay: date(2026, 3, 4, calendar)).count == 2)
    }

    @Test func leapMonthAndFullDateLabelsRemainAvailable() {
        let calendar = makeCalendar("UTC", firstWeekday: 2)
        let day = date(2028, 2, 29, calendar)
        #expect(MonthGridBuilder(calendar: calendar).buildMonth(for: day).compactMap(\.date).count == 29)
        #expect(MovieNightCalendarDateLabel.full(day, calendar: calendar).contains("2028"))
        #expect(MovieNightCalendarDateLabel.day(day, eventCount: 0, calendar: calendar).contains("keine Filmabende"))
        #expect(MovieNightCalendarDateLabel.day(day, eventCount: 1, calendar: calendar).contains("1 Filmabend"))
        #expect(MovieNightCalendarDateLabel.day(day, eventCount: 3, calendar: calendar).contains("3 Filmabende"))
    }

    private func makeCalendar(_ zone: String, firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: "de_DE")
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func event(_ start: Date, status: MovieNightEvent.Status = .open) -> MovieNightEvent {
        MovieNightEvent(groupId: "local", proposedStart: start, createdAt: start, updatedAt: start,
            proposerUserId: UUID(), proposerName: "Lokales Mitglied", suggestedMovie: nil, note: nil, status: status)
    }
}
