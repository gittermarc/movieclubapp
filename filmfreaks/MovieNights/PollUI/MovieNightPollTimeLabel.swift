import Foundation

/// A display value for one instant. The device can add a second reading, never
/// reinterpret the poll's UTC minute or supply a missing planning zone.
nonisolated struct MovieNightPollTimeLabel: Equatable, Sendable {
    nonisolated struct CalendarDay: Equatable, Sendable {
        let day: String
        let month: String
        let weekday: String
        let year: String
        let time: String
    }

    let calendarDay: CalendarDay?
    let primary: String
    let secondary: String?
    let accessibilityLabel: String

    var text: String {
        guard let secondary else { return primary }
        return primary + "\n" + secondary
    }

    init(date: Date, planningTimeZoneID: String?, deviceTimeZone: TimeZone = .current) {
        guard let planningTimeZoneID, let zone = TimeZone(identifier: planningTimeZoneID) else {
            let local = Self.reading(date, in: deviceTimeZone)
            calendarDay = nil
            primary = "Gerätezeit: " + local.short
            secondary = nil
            accessibilityLabel = "Gerätezeit: " + local.spoken
            return
        }

        let planned = Self.reading(date, in: zone)
        calendarDay = planned.day
        primary = planned.short
        if zone.secondsFromGMT(for: date) != deviceTimeZone.secondsFromGMT(for: date) {
            let local = Self.reading(date, in: deviceTimeZone)
            secondary = "Bei dir: " + local.short
            accessibilityLabel = planned.spoken + ". Bei dir: " + local.spoken
        } else {
            secondary = nil
            accessibilityLabel = planned.spoken
        }
    }

    static func offset(for date: Date, in zone: TimeZone) -> String {
        let seconds = zone.secondsFromGMT(for: date)
        let minutes = abs(seconds) / 60
        return (seconds < 0 ? "UTC-" : "UTC+") + String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    // Fixed German civil notation, independent of the user's language, 12-hour
    // preference and selected calendar. Gregorian weekdays start with Sunday.
    private static let weekdays = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]

    private static let months = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun",
                                 "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]

    private static func reading(_ date: Date, in zone: TimeZone) -> (short: String, spoken: String, day: CalendarDay?) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.weekday, .day, .month, .year, .hour, .minute], from: date)
        guard let weekday = parts.weekday, weekdays.indices.contains(weekday - 1),
              let day = parts.day, let month = parts.month, months.indices.contains(month - 1), let year = parts.year,
              let hour = parts.hour, let minute = parts.minute else {
            return ("Zeit nicht lesbar", "Zeit nicht lesbar", nil)
        }
        let name = weekdays[weekday - 1]
        let stamp = String(format: "%02d.%02d.%04d", day, month, year)
        let clock = String(format: "%02d:%02d Uhr", hour, minute)
        let repeated = MovieNightPollLocalTime.alternate(for: date, in: zone) != nil
        let suffix = repeated ? " (\(offset(for: date, in: zone)))" : ""
        let block = CalendarDay(day: String(format: "%02d", day), month: months[month - 1],
            weekday: name, year: String(format: "%04d", year), time: clock + suffix)
        return ("\(name.prefix(2))., \(stamp) · \(clock)\(suffix)", "\(name), \(stamp), \(clock)\(suffix)", block)
    }
}
