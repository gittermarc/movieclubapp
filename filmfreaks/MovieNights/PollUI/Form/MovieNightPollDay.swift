import Foundation

/// Civil components only. Month navigation and wheel input never construct
/// a possibly normalized local instant on the selected day.
nonisolated struct MovieNightPollDay: Hashable, Comparable, Sendable, Identifiable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(date: Date, zone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    var id: String { key }
    var key: String { String(format: "%04d-%02d-%02d", year, month, day) }
    var stamp: String { String(format: "%02d.%02d.%04d", day, month, year) }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    func at(_ time: MovieNightPollStartTime) -> MovieNightPollLocalTime {
        MovieNightPollLocalTime(year: year, month: month, day: day, hour: time.hour, minute: time.minute)
    }
}

nonisolated struct MovieNightPollStartTime: Hashable, Sendable {
    let hour: Int
    let minute: Int

    static let standard = Self(hour: 20, minute: 0)
    static let common = [Self(hour: 19, minute: 0), Self(hour: 19, minute: 30), standard]
    static let presets = common + [Self(hour: 20, minute: 15)]

    var key: String { String(format: "%02d%02d", hour, minute) }
    var text: String { String(format: "%02d:%02d", hour, minute) }
}
