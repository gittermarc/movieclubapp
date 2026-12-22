import Foundation

nonisolated enum MovieNightPollTimeOccurrence: String, CaseIterable, Identifiable, Sendable {
    case first, last
    var id: String { rawValue }
    var title: String { self == .first ? "Erstes Mal" : "Zweites Mal" }
}

/// A wall minute has no device calendar, clock or implicit choice of occurrence.
/// Only a new draft defaults to Berlin. Stored minutes never pass through this default.
nonisolated struct MovieNightPollLocalTime: Equatable, Sendable {
    static let defaultZoneID = "Europe/Berlin"

    let year: Int
    let month: Int
    let day: Int
    let hour: Int
    let minute: Int

    func resolved(in zoneID: String, occurrence: MovieNightPollTimeOccurrence? = nil) throws -> Date {
        try Self.select(candidates(in: zoneID), occurrence: occurrence)
    }

    static func select(_ candidates: [Date], occurrence: MovieNightPollTimeOccurrence?) throws -> Date {
        guard let first = candidates.first, let last = candidates.last else { throw gap }
        guard first != last else { return first }
        guard let occurrence else {
            throw MovieNightPollError.invalidInput("Diese Uhrzeit kommt zweimal vor. Wähle das erste oder zweite Mal.")
        }
        return occurrence == .first ? first : last
    }

    func candidates(in zoneID: String) throws -> [Date] {
        guard let zone = TimeZone(identifier: zoneID) else { throw MovieNightPollError.unreadable }
        guard year >= 1, year <= 9999, month >= 1, month <= 12, day >= 1, day <= 31 else {
            throw Self.invalidDay
        }
        guard hour >= 0, hour <= 23, minute >= 0, minute <= 59 else {
            throw MovieNightPollError.invalidInput("Wähle eine Uhrzeit zwischen 00:00 und 23:59 Uhr.")
        }
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        guard let nominal = utc.date(from: components), matches(nominal, in: utc) else {
            throw Self.invalidDay
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let anchor = nominal.addingTimeInterval(-172_800)
        var values: Set<Date> = []
        let policies: [Calendar.RepeatedTimePolicy] = [.first, .last]
        for policy in policies {
            if let candidate = calendar.nextDate(after: anchor, matching: components,
                matchingPolicy: .strict, repeatedTimePolicy: policy, direction: .forward),
               abs(candidate.timeIntervalSince(nominal)) <= 172_800, matches(candidate, in: calendar) {
                values.insert(candidate)
            }
        }
        guard let candidate = values.first else { throw Self.gap }
        // Some calendars return the same instant for both policies when all civil
        // components are specified. Never infer a time unless one strict match exists.
        if values.count == 1, let other = Self.alternate(for: candidate, in: zone),
           matches(other, in: calendar) {
            values.insert(other)
        }
        return values.sorted()
    }

    /// The alternative must really use the other offset at that instant.
    /// Shared by strict resolution and display without a calendar search per cell.
    static func alternate(for date: Date, in zone: TimeZone) -> Date? {
        let current = zone.secondsFromGMT(for: date)
        for distance in [-86_400.0, 86_400.0] {
            let other = zone.secondsFromGMT(for: date.addingTimeInterval(distance))
            guard other != current else { continue }
            let candidate = date.addingTimeInterval(TimeInterval(current - other))
            if zone.secondsFromGMT(for: candidate) == other { return candidate }
        }
        return nil
    }

    private func matches(_ date: Date, in calendar: Calendar) -> Bool {
        let local = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return local.year == year && local.month == month && local.day == day
            && local.hour == hour && local.minute == minute && local.second == 0
    }

    private static let invalidDay = MovieNightPollError.invalidInput(
        "Dieses Datum gibt es nicht. Prüfe Tag, Monat und Jahr.")
    private static let gap = MovieNightPollError.invalidInput(
        "Diese Uhrzeit gibt es an diesem Tag nicht. Wähle eine andere Uhrzeit.")
}
