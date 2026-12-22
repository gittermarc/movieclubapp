import Foundation

/// Only successfully resolved minutes enter the list. Binding to the shared
/// time is explicit and transient, never inferred from the numeric value.
nonisolated struct MovieNightPollOptionDraft: Equatable, Sendable, Identifiable {
    let day: MovieNightPollDay
    let time: MovieNightPollStartTime
    let isShared: Bool
    let occurrence: MovieNightPollTimeOccurrence?
    let value: MovieNightPollDateOption

    var id: UUID { value.id }
    var key: String {
        day.key + "." + time.key + (occurrence.map { "." + $0.rawValue } ?? "")
    }

    init(id: UUID, day: MovieNightPollDay, time: MovieNightPollStartTime, isShared: Bool,
         occurrence: MovieNightPollTimeOccurrence?, zoneID: String, now: Date) throws {
        self.day = day
        self.time = time
        self.isShared = isShared
        var candidates: [Date] = []
        do {
            candidates = try day.at(time).candidates(in: zoneID)
            let date = try MovieNightPollLocalTime.select(candidates, occurrence: occurrence)
            guard date > now else {
                throw MovieNightPollError.invalidInput(
                    "Diese Zeit liegt nicht mehr in der Zukunft. Wähle eine spätere Uhrzeit oder einen anderen Tag.")
            }
            self.occurrence = candidates.count == 2 ? occurrence : nil
            value = try MovieNightPollDateOption(id: id, startDate: date)
        } catch {
            throw MovieNightPollDayIssue(day: day, time: time, reason: error.localizedDescription,
                candidates: candidates)
        }
    }
}

nonisolated struct MovieNightPollDayIssue: LocalizedError, Equatable, Sendable {
    let day: MovieNightPollDay
    let time: MovieNightPollStartTime
    let reason: String
    let candidates: [Date]

    init(day: MovieNightPollDay, time: MovieNightPollStartTime, reason: String, candidates: [Date] = []) {
        self.day = day
        self.time = time
        self.reason = reason
        self.candidates = candidates
    }

    var errorDescription: String? { "\(day.stamp) um \(time.text) Uhr. \(reason)" }
}
