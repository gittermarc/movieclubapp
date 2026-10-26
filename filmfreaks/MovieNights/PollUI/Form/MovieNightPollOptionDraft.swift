import Foundation

nonisolated enum MovieNightPollTimeOccurrence: String, CaseIterable, Identifiable, Sendable {
    case first, last
    var id: String { rawValue }
    var title: String { self == .first ? "Erstes Mal" : "Zweites Mal" }
}

/// Wall-clock input stays text until an exact valid instant has been chosen.
/// Calendar normalization must never silently move a nonexistent DST time.
nonisolated struct MovieNightPollOptionDraft: Equatable, Sendable, Identifiable {
    let id: UUID
    var dateText: String
    var timeText: String
    var occurrence: MovieNightPollTimeOccurrence?

    init(id: UUID = UUID(), dateText: String = "", timeText: String = "",
         occurrence: MovieNightPollTimeOccurrence? = nil) {
        self.id = id
        self.dateText = dateText
        self.timeText = timeText
        self.occurrence = occurrence
    }

    func candidates(in zoneID: String) throws -> [Date] {
        guard let zone = TimeZone(identifier: zoneID) else {
            throw MovieNightPollError.invalidInput("Wähle eine gültige Planungszeitzone, zum Beispiel Europe/Berlin.")
        }
        let date = try numbers(dateText, separator: ".", lengths: [2, 2, 4],
            message: "Trage das Datum vollständig als TT.MM.JJJJ ein.")
        let time = try numbers(timeText, separator: ":", lengths: [2, 2],
            message: "Trage die Uhrzeit vollständig als HH:mm ein.")
        guard (1...9999).contains(date[2]), (1...12).contains(date[1]),
              (1...31).contains(date[0]), (0...23).contains(time[0]), (0...59).contains(time[1]) else {
            throw MovieNightPollError.invalidInput("Prüfe Datum und Uhrzeit dieser Option.")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let components = DateComponents(year: date[2], month: date[1], day: date[0],
            hour: time[0], minute: time[1], second: 0)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let nominal = utc.date(from: components), matches(nominal, in: utc, components: components) else {
            throw MovieNightPollError.invalidInput("Dieses Kalenderdatum gibt es nicht.")
        }
        let anchor = nominal.addingTimeInterval(-172_800)
        var values: [Date] = []
        let policies: [Calendar.RepeatedTimePolicy] = [.first, .last]
        for policy in policies {
            if let candidate = calendar.nextDate(after: anchor, matching: components,
                matchingPolicy: .strict, repeatedTimePolicy: policy, direction: .forward),
               abs(candidate.timeIntervalSince(nominal)) <= 172_800,
               matches(candidate, in: calendar, components: components), !values.contains(candidate) {
                values.append(candidate)
            }
        }
        guard !values.isEmpty else {
            throw MovieNightPollError.invalidInput("Diese Ortszeit gibt es in der Planungszeitzone nicht. Prüfe die Sommerzeitumstellung.")
        }
        return values.sorted()
    }

    func resolved(in zoneID: String) throws -> MovieNightPollDateOption {
        let values = try candidates(in: zoneID)
        let selected: Date
        if values.count > 1 {
            guard let occurrence else {
                throw MovieNightPollError.invalidInput("Diese Uhrzeit kommt bei der Zeitumstellung zweimal vor. Wähle das erste oder zweite Mal.")
            }
            selected = occurrence == .first ? values[0] : values[values.count - 1]
        } else { selected = values[0] }
        return try MovieNightPollDateOption(id: id, startDate: selected)
    }

    func preview(in zoneID: String) throws -> String {
        let option = try resolved(in: zoneID)
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: zoneID)
        formatter.setLocalizedDateFormatFromTemplate("EEEE dd MMM yyyy HHmm zzzz")
        return formatter.string(from: option.startDate)
    }

    private func numbers(_ text: String, separator: Character, lengths: [Int], message: String) throws -> [Int] {
        let pieces = text.split(separator: separator, omittingEmptySubsequences: false)
        guard pieces.count == lengths.count else { throw MovieNightPollError.invalidInput(message) }
        var values: [Int] = []
        for (index, piece) in pieces.enumerated() {
            guard piece.count == lengths[index], piece.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }),
                  let value = Int(piece) else { throw MovieNightPollError.invalidInput(message) }
            values.append(value)
        }
        return values
    }

    private func matches(_ date: Date, in calendar: Calendar, components: DateComponents) -> Bool {
        let actual = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return actual.year == components.year && actual.month == components.month && actual.day == components.day
            && actual.hour == components.hour && actual.minute == components.minute && actual.second == 0
    }
}
