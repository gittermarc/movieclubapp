import Foundation

/// One local day and one Gregorian calendar for the entire projection.
nonisolated struct YearInReviewCalendar: Equatable, Sendable {
    nonisolated enum Placement: Equatable, Sendable {
        case undated
        case future
        case dated(year: Int, month: Int)
    }

    nonisolated struct Periods: Equatable, Sendable {
        let selected: Range<Date>
        let previous: Range<Date>
    }

    let currentYear: Int
    let currentMonth: Int
    private let now: Date
    private let calendar: Calendar

    init(now: Date, timeZone: TimeZone, locale: Locale = Locale(identifier: "en_US_POSIX")) {
        var calendar = Calendar(identifier: .gregorian)
        // Snapshot even an autoupdating input. Keep the zone's transitions.
        calendar.locale = Locale(identifier: locale.identifier)
        calendar.timeZone = TimeZone(identifier: timeZone.identifier) ?? timeZone
        self.calendar = calendar
        self.now = now
        currentYear = calendar.component(.year, from: now)
        currentMonth = calendar.component(.month, from: now)
    }

    func placement(of watchedDate: Date?) -> Placement {
        guard let watchedDate else { return .undated }
        if watchedDate > now && !calendar.isDate(watchedDate, inSameDayAs: now) {
            return .future
        }
        let parts = calendar.dateComponents([.year, .month], from: watchedDate)
        guard let year = parts.year, let month = parts.month else { return .undated }
        return .dated(year: year, month: month)
    }

    /// Reuse the admission rule and the frozen Gregorian zone for the day label.
    func day(of watchedDate: Date?, year: Int, month: Int) -> Int? {
        guard let watchedDate, placement(of: watchedDate) == .dated(year: year, month: month) else {
            return nil
        }
        return calendar.component(.day, from: watchedDate)
    }

    /// Compare adjacent calendar years even if the earlier one has no films.
    func periods(for year: Int) -> Periods? {
        guard year > 0, year <= currentYear,
              let start = yearStart(year), let previousStart = yearStart(year - 1),
              previousStart < start else { return nil }
        if year < currentYear {
            guard let end = yearStart(year + 1), start < end else { return nil }
            return Periods(selected: start..<end, previous: previousStart..<start)
        }

        guard let end = calendar.dateInterval(of: .day, for: now)?.end,
              let previousEnd = previousCutoff(), start < end, previousStart < previousEnd else {
            return nil
        }
        return Periods(selected: start..<end, previous: previousStart..<previousEnd)
    }

    /// Recover the inclusive local boundary without subtracting a fixed duration.
    func lastDay(in period: Range<Date>) -> (month: Int, day: Int)? {
        guard let last = calendar.date(byAdding: .day, value: -1, to: period.upperBound),
              period.contains(last) else { return nil }
        return (calendar.component(.month, from: last), calendar.component(.day, from: last))
    }

    private func yearStart(_ year: Int) -> Date? {
        let first = DateComponents(year: year, month: 1, day: 1)
        guard let date = calendar.date(from: first) else { return nil }
        return calendar.startOfDay(for: date)
    }

    private func previousCutoff() -> Date? {
        var day = calendar.dateComponents([.month, .day], from: now)
        day.year = currentYear - 1
        // Match the inclusive day first. Moving tomorrow back a year would
        // include February 29 when today is February 28 of a common year.
        if day.month == 2 && day.day == 29 { day.day = 28 }
        guard let date = calendar.date(from: day) else { return nil }
        return calendar.dateInterval(of: .day, for: date)?.end
    }
}
