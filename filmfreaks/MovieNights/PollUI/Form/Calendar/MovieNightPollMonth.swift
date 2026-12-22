import Foundation

/// The caller has already converted the clock to the planning zone. Neutral
/// dates keep the grid independent of device calendars and DST changes.
nonisolated struct MovieNightPollMonth: Sendable {
    nonisolated struct Day: Identifiable, Sendable {
        let date: MovieNightPollDay
        let label: String
        let shortLabel: String
        let isToday: Bool
        let isPast: Bool
        let count: Int

        var id: MovieNightPollDay { date }
        var selected: Bool { count > 0 }
        var times: String { count == 1 ? "1 Zeit" : "\(count) Zeiten" }
        var value: String {
            let status = selected ? "Ausgewählt, \(times)" : "Nicht ausgewählt"
            if isPast { return selected ? "Vergangen, \(status)" : "Vergangen" }
            return isToday ? "Heute, \(status)" : status
        }
        var hint: String {
            if isPast { return "Dieser Tag liegt in der Vergangenheit." }
            if count > 1 { return "Uhrzeiten für diesen Tag verwalten" }
            return selected ? "Termin entfernen" : "Termin mit der gemeinsamen Startzeit hinzufügen"
        }
    }

    nonisolated struct Slot: Identifiable, Sendable {
        let id: MovieNightCalendarDayItem.ID
        let day: Day?
    }

    private static let calendar: Calendar = {
        var result = Calendar(identifier: .gregorian)
        result.locale = Locale(identifier: "de_DE")
        result.timeZone = .gmt
        result.firstWeekday = 2
        return result
    }()
    static let weekdays = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    let title: String
    let previous: MovieNightPollDay?
    let next: MovieNightPollDay?
    let weeks: [[Slot]]
    let days: [Day]

    init(month: MovieNightPollDay, today: MovieNightPollDay, counts: [MovieNightPollDay: Int]) {
        let calendar = Self.calendar
        let year = month.year
        let number = month.month
        guard year >= 1, year <= 9999, number >= 1, number <= 12,
              let start = calendar.date(from: DateComponents(year: year, month: number, day: 1)) else {
            title = "Ungültiger Monat"
            previous = nil
            next = nil
            weeks = []
            days = []
            return
        }
        let monthName = "\(calendar.monthSymbols[number - 1]) \(year)"
        title = monthName
        previous = Self.neighbor(of: start, offset: -1)
        next = Self.neighbor(of: start, offset: 1)
        let symbols = calendar.weekdaySymbols
        let items = MonthGridBuilder(calendar: calendar).buildMonth(for: start)
        let slots = items.enumerated().map { index, item -> Slot in
            guard let date = item.date else { return Slot(id: item.id, day: nil) }
            let day = calendar.component(.day, from: date)
            let key = MovieNightPollDay(year: year, month: number, day: day)
            let weekday = symbols[(index + calendar.firstWeekday - 1) % 7]
            return Slot(id: item.id, day: Day(date: key, label: "\(weekday), \(day). \(monthName)",
                shortLabel: "\(Self.weekdays[index % 7]), \(day).\(number).",
                isToday: key == today, isPast: key < today, count: counts[key, default: 0]))
        }
        weeks = stride(from: 0, to: slots.count, by: 7).map { Array(slots[$0..<($0 + 7)]) }
        days = slots.compactMap(\.day)
    }

    private static func neighbor(of start: Date, offset: Int) -> MovieNightPollDay? {
        guard let date = calendar.date(byAdding: .month, value: offset, to: start),
              calendar.component(.era, from: date) == 1 else { return nil }
        let day = MovieNightPollDay(date: date, zone: .gmt)
        return day.year <= 9999 ? day : nil
    }
}
