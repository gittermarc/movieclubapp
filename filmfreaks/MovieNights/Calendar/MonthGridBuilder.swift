import Foundation

nonisolated struct MovieNightCalendarDayItem: Identifiable, Equatable, Sendable {
    nonisolated enum ID: Hashable, Sendable {
        case day(Date)
        case blank(month: Date, slot: Int)
    }
    let id: ID
    let date: Date?
}

nonisolated struct MonthGridBuilder {
    let calendar: Calendar

    func buildMonth(for anyDateInMonth: Date) -> [MovieNightCalendarDayItem] {
        let components = calendar.dateComponents([.year, .month], from: anyDateInMonth)
        let startOfMonth = calendar.date(from: components) ?? anyDateInMonth
        guard let range = calendar.range(of: .day, in: .month, for: startOfMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        let leadingEmpty = ((firstWeekday - calendar.firstWeekday) + 7) % 7
        var items: [MovieNightCalendarDayItem] = []
        items.reserveCapacity(leadingEmpty + range.count)
        for _ in 0..<leadingEmpty {
            items.append(MovieNightCalendarDayItem(id: .blank(month: startOfMonth, slot: items.count), date: nil))
        }
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                items.append(MovieNightCalendarDayItem(id: .day(date), date: date))
            }
        }
        let remainder = items.count % 7
        if remainder != 0 {
            for _ in 0..<(7 - remainder) {
                items.append(MovieNightCalendarDayItem(id: .blank(month: startOfMonth, slot: items.count), date: nil))
            }
        }
        return items
    }
}
