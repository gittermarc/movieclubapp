import Foundation

/// A presentation projection of the already selected snapshot, not a new data source.
struct MovieNightCalendarMonthPresentation {
    let calendar: Calendar
    let items: [MovieNightCalendarDayItem]
    let eventsByDay: [Date: [MovieNightEvent]]

    init(monthAnchor: Date, events: [MovieNightEvent], calendar: Calendar = .current) {
        self.calendar = calendar
        items = MonthGridBuilder(calendar: calendar).buildMonth(for: monthAnchor)
        eventsByDay = Dictionary(grouping: events, by: { calendar.startOfDay(for: $0.proposedStart) })
    }

    var dates: [Date] { items.compactMap(\.date) }

    func events(on date: Date) -> [MovieNightEvent] {
        eventsByDay[calendar.startOfDay(for: date)] ?? []
    }

    func agendaDays(selectedDay: Date) -> [MovieNightCalendarDayItem] {
        items.filter { item in
            guard let date = item.date else { return false }
            return !events(on: date).isEmpty || calendar.isDate(date, inSameDayAs: selectedDay)
        }
    }
}
