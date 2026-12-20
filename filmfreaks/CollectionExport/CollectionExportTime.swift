import Foundation

/// Snapshot the time inputs once per request. Format using ASCII digits regardless of device settings.
nonisolated struct CollectionExportTime: Sendable {
    let exportedAt: Date
    let timeZone: TimeZone
    private let local: Calendar
    private let utc: Calendar

    init(exportedAt: Date, calendar: Calendar, timeZone: TimeZone, locale: Locale) {
        let zone = TimeZone(identifier: timeZone.identifier) ?? timeZone
        var fixed = calendar.identifier == .gregorian ? calendar : Calendar(identifier: .gregorian)
        fixed.locale = Locale(identifier: locale.identifier)
        fixed.timeZone = zone
        self.exportedAt = exportedAt
        self.timeZone = zone
        local = fixed
        fixed.timeZone = .gmt
        utc = fixed
    }

    func instant(_ date: Date) throws -> String {
        // Keep the original second across midnight and zone changes, including before 1970.
        let timestamp = date.timeIntervalSince1970
        guard timestamp.isFinite, abs(timestamp) < 1_000_000_000_000 else {
            throw CollectionExportProjectionError.unrepresentableDate
        }
        let seconds = floor(timestamp)
        let fraction = min(999, Int(((timestamp - seconds) * 1_000).rounded()))
        let value = Date(timeIntervalSince1970: seconds)
        let parts = utc.dateComponents([.era, .year, .month, .day, .hour, .minute, .second], from: value)
        let day = try dateString(parts)
        guard let h = parts.hour, let m = parts.minute, let s = parts.second else {
            throw CollectionExportProjectionError.unrepresentableDate
        }
        return "\(day)T\(digits(h)):\(digits(m)):\(digits(s)).\(digits(fraction, width: 3))Z"
    }

    func day(_ date: Date) throws -> String {
        try dateString(local.dateComponents([.era, .year, .month, .day], from: date))
    }

    private func dateString(_ parts: DateComponents) throws -> String {
        guard parts.era == 1, let year = parts.year, year >= 1, year <= 9999,
              let month = parts.month, let day = parts.day else {
            throw CollectionExportProjectionError.unrepresentableDate
        }
        return "\(digits(year, width: 4))-\(digits(month))-\(digits(day))"
    }

    private func digits(_ value: Int, width: Int = 2) -> String {
        let number = String(value)
        return String(repeating: "0", count: max(0, width - number.count)) + number
    }
}
