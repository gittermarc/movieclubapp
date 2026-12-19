import Foundation

/// A complete reading, including the zone in effect when the instant was sampled.
nonisolated struct YearInReviewMoment: Sendable {
    nonisolated struct Day: Equatable, Sendable {
        let start: Date
        let zone: TimeZone
        let locale: Locale
        let number: Int
    }

    let day: Day
    let calendar: YearInReviewCalendar

    init(now: Date, timeZone: TimeZone, locale: Locale) {
        let zone = TimeZone(identifier: timeZone.identifier) ?? timeZone
        let frozenLocale = Locale(identifier: locale.identifier)
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.locale = frozenLocale
        gregorian.timeZone = zone
        day = Day(start: gregorian.startOfDay(for: now), zone: zone, locale: frozenLocale,
                  number: gregorian.component(.day, from: now))
        calendar = YearInReviewCalendar(now: now, timeZone: zone, locale: frozenLocale)
    }
}

@MainActor
struct YearInReviewClock {
    let read: @MainActor () -> YearInReviewMoment

    init(_ read: @escaping @MainActor () -> YearInReviewMoment) {
        self.read = read
    }

    static let live = YearInReviewClock {
        YearInReviewMoment(now: Date(), timeZone: .current, locale: .current)
    }
}
