import Foundation

nonisolated struct MovieNightPollDateOption: Codable, Equatable, Hashable, Sendable, Identifiable {
    let id: UUID
    /// Exact UTC minutes since Unix epoch. Calendar/time-zone changes never
    /// reinterpret this instant. DST is resolved by the caller's Calendar.
    let utcMinute: Int64
    var startDate: Date { Date(timeIntervalSince1970: Double(utcMinute) * 60) }

    init(id: UUID = UUID(), utcMinute: Int64) { self.id = id; self.utcMinute = utcMinute }

    init(id: UUID = UUID(), startDate: Date) throws {
        let seconds = startDate.timeIntervalSince1970
        guard seconds.isFinite, seconds.truncatingRemainder(dividingBy: 60) == 0,
              abs(seconds) <= 9_007_199_254_740_000 else {
            throw MovieNightPollError.invalidInput("Datumsoptionen müssen minutengenau sein.")
        }
        self.id = id; utcMinute = Int64(seconds / 60)
    }
}

nonisolated struct MovieNightDatePollContent: Codable, Equatable, Sendable {
    var schemaVersion = 1
    var kind = "date"
    let contentRevision: UUID
    let planningTimeZoneID: String
    let options: [MovieNightPollDateOption]
    static let keys: Set<String> = ["schemaVersion", "kind", "contentRevision", "planningTimeZoneID", "options"]

    func validate() throws {
        guard schemaVersion == 1, kind == "date", TimeZone(identifier: planningTimeZoneID) != nil else {
            throw MovieNightPollError.unreadable
        }
        guard options.count >= MovieNightPollLimits.minimumOptions,
              options.count <= MovieNightPollLimits.maximumOptions,
              Set(options.map(\.id)).count == options.count,
              Set(options.map(\.utcMinute)).count == options.count else {
            throw MovieNightPollError.invalidInput("Eine Terminabstimmung benötigt zwei bis zwölf unterschiedliche Termine.")
        }
        for option in options {
            guard abs(Double(option.utcMinute)) <= 150_119_987_579_000 else { throw MovieNightPollError.unreadable }
        }
    }

    static let expiredMessage = "Alle Termine müssen in der Zukunft liegen. Wähle für vergangene oder gerade beginnende Termine eine spätere Uhrzeit oder ein anderes Datum."

    func validatePublication(at now: Date) throws {
        try validate()
        guard now.timeIntervalSince1970.isFinite,
              options.allSatisfy({ $0.startDate > now }) else {
            throw MovieNightPollError.invalidInput(Self.expiredMessage)
        }
    }
}
