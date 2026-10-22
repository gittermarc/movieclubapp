import Foundation

/// Presentation values captured with the same clock/calendar as the selection.
nonisolated struct ClubHomeMovieNightTiming: Equatable, Sendable {
    enum Day: Equatable, Sendable {
        case today
        case earlierDay
        case upcoming
    }

    let day: Day
    let hasReachedStart: Bool

    init(start: Date, now: Date, calendar: Calendar, timeZone: TimeZone) {
        var calendar = calendar
        calendar.timeZone = timeZone
        hasReachedStart = start <= now
        if calendar.isDate(start, inSameDayAs: now) {
            day = .today
        } else {
            day = hasReachedStart ? .earlierDay : .upcoming
        }
    }

    func heading(start: Date, calendar: Calendar, locale: Locale, timeZone: TimeZone) -> String {
        switch day {
        case .today: return "Heute"
        case .upcoming: return "Nächster Filmabend"
        case .earlierDay:
            let date = start.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
                .day().month(.wide).year())
            return "Filmabend vom \(date)"
        }
    }

    var notice: String? {
        hasReachedStart
            ? "Der vorgesehene Beginn ist erreicht. Die Durchführung ist nicht bestätigt."
            : nil
    }
}
