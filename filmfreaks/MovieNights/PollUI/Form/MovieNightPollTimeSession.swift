import Foundation

/// A sheet edits a private proposal. Only the explicit action on a valid
/// proposal may replace the draft. The sheet identity survives theme changes.
nonisolated struct MovieNightPollTimeSession: Identifiable, Equatable, Sendable {
    nonisolated enum Target: Equatable, Sendable {
        case shared
        case new(MovieNightPollDay, shared: MovieNightPollStartTime)
        case existing(MovieNightPollOptionDraft)
    }

    let id = UUID()
    let target: Target
    private(set) var time: MovieNightPollStartTime
    private(set) var occurrences: [MovieNightPollDay: MovieNightPollTimeOccurrence] = [:]
    var issue: MovieNightPollDayIssue?

    init(target: Target, time: MovieNightPollStartTime, issue: MovieNightPollDayIssue? = nil) {
        self.target = target
        self.time = time
        self.issue = issue
    }

    mutating func setTime(_ value: MovieNightPollStartTime) {
        guard value != time else { return }
        time = value
        occurrences.removeAll()
        issue = nil
    }

    mutating func choose(_ occurrence: MovieNightPollTimeOccurrence, for candidate: MovieNightPollDayIssue) {
        guard candidate == issue, candidate.time == time, candidate.candidates.count == 2 else { return }
        occurrences[candidate.day] = occurrence
        issue = .init(day: candidate.day, time: time,
            reason: "\(occurrence.title) ausgewählt. Bestätige deine Wahl.",
            candidates: candidate.candidates)
    }

    func change(adding: Bool) -> MovieNightPollTimeChange {
        switch target {
        case .shared:
            return .shared(time)
        case .new(let day, let original):
            return .add(day, individual: time == original ? nil : time)
        case .existing(let option):
            return adding ? .add(option.day, individual: time) : .change(option.id, time)
        }
    }
}
