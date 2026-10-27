import Foundation

/// The supplied source state, not the contents of the person's calendar.
nonisolated struct MovieNightCalendarSource: Codable, Hashable, Sendable {
    let event: MovieNightEvent
    let term: MovieNightTermIdentity
    let groupName: String

    init(event: MovieNightEvent, groupName: String) throws {
        self.event = event
        term = try event.termIdentity()
        self.groupName = groupName
    }

    init(event: MovieNightEvent, term: MovieNightTermIdentity, groupName: String) {
        self.event = event
        self.term = term
        self.groupName = groupName
    }
}

nonisolated struct MovieNightCalendarDraft: Equatable, Sendable {
    let title: String
    let start: Date
    let end: Date
    let notes: String?
    let location: String?
    let url: URL?

    init(source: MovieNightCalendarSource) {
        let film = source.event.suggestedMovie?.title.trimmingCharacters(in: .whitespacesAndNewlines)
        title = film.map { $0.isEmpty ? "Filmabend" : "Filmabend: \($0)" } ?? "Filmabend"
        start = source.event.proposedStart
        end = start.addingTimeInterval(2 * 60 * 60)
        let group = source.groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        var lines = ["The Movie Club · Gruppe: \(group.isEmpty ? source.event.groupId : group)"]
        if let note = source.event.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append(note)
        }
        lines.append("Persönliche Kalenderkopie. Änderungen in The Movie Club werden nicht automatisch übernommen.")
        lines.append("Das Ende nach zwei Stunden ist ein veränderbarer Vorschlag, keine geplante Abenddauer.")
        notes = lines.joined(separator: "\n\n")
        location = nil
        url = nil
    }
}
