import Foundation

/// An unsaved poll is transient UI input, never a second domain collection.
nonisolated struct MovieNightPollCreateDraft: Equatable, Sendable {
    var title = ""
    var note = ""
    var planningTimeZoneID: String
    var options: [MovieNightPollOptionDraft]

    init(planningTimeZoneID: String) {
        self.planningTimeZoneID = planningTimeZoneID
        options = [MovieNightPollOptionDraft(), MovieNightPollOptionDraft()]
    }

    mutating func addOption() {
        guard options.count < MovieNightPollLimits.maximumOptions else { return }
        options.append(MovieNightPollOptionDraft())
    }

    mutating func removeOption(id: UUID) {
        guard options.count > MovieNightPollLimits.minimumOptions else { return }
        options.removeAll { $0.id == id }
    }

    func command(groupID: String, creatorID: UUID, operationID: UUID, pollID: UUID,
                 resultEventID: UUID, contentRevision: UUID, now: Date) throws -> MovieNightPollCommand {
        try MovieNightPoll.validateText(title: title, note: note.isEmpty ? nil : note)
        guard options.count >= MovieNightPollLimits.minimumOptions,
              options.count <= MovieNightPollLimits.maximumOptions else {
            throw MovieNightPollError.invalidInput("Lege zwei bis zwölf Terminoptionen an.")
        }
        let resolved = try options.map { try $0.resolved(in: planningTimeZoneID) }
        guard Set(resolved.map(\.utcMinute)).count == resolved.count else {
            throw MovieNightPollError.invalidInput("Zwei Optionen bezeichnen denselben Zeitpunkt. Entferne oder ändere das Duplikat.")
        }
        return try MovieNightPollCommand.createDatePoll(groupID: groupID, creatorID: creatorID,
            title: title, note: note.isEmpty ? nil : note, options: resolved,
            planningTimeZoneID: planningTimeZoneID, pollID: pollID, resultEventID: resultEventID,
            contentRevision: contentRevision, operationID: operationID, now: now)
    }
}
