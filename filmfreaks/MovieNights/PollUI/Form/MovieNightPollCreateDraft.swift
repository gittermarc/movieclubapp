import Foundation

/// An unsaved poll is transient UI input, never a second domain collection.
nonisolated struct MovieNightPollCreateDraft: Equatable, Sendable {
    var title = ""
    var note = ""
    var planningTimeZoneID: String {
        didSet {
            guard planningTimeZoneID != oldValue else { return }
            for index in options.indices { options[index].resetResolution() }
        }
    }
    var options: [MovieNightPollOptionDraft]

    init(planningTimeZoneID: String = MovieNightPollLocalTime.defaultZoneID) {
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

    mutating func prepareOptions() {
        for index in options.indices { options[index].prepare(in: planningTimeZoneID) }
    }

    /// Validate the form without repeatedly encoding and decoding a poll in the view.
    func validatedContent(revision: UUID, at now: Date) throws -> MovieNightDatePollContent {
        try MovieNightPoll.validateText(title: title, note: note.isEmpty ? nil : note)
        guard options.count >= MovieNightPollLimits.minimumOptions,
              options.count <= MovieNightPollLimits.maximumOptions else {
            throw MovieNightPollError.invalidInput("Lege zwei bis zwölf Terminoptionen an.")
        }
        let resolved = try options.map { try $0.resolved(in: planningTimeZoneID) }
        guard Set(resolved.map(\.utcMinute)).count == resolved.count else {
            throw MovieNightPollError.invalidInput("Zwei Optionen bezeichnen denselben Zeitpunkt. Entferne oder ändere das Duplikat.")
        }
        let content = MovieNightDatePollContent(contentRevision: revision,
            planningTimeZoneID: planningTimeZoneID, options: resolved)
        try content.validatePublication(at: now)
        return content
    }

    func command(groupID: String, creatorID: UUID, operationID: UUID, pollID: UUID,
                 resultEventID: UUID, contentRevision: UUID, now: Date) throws -> MovieNightPollCommand {
        let content = try validatedContent(revision: contentRevision, at: now)
        return try MovieNightPollCommand.createDatePoll(groupID: groupID, creatorID: creatorID,
            title: title, note: note.isEmpty ? nil : note, options: content.options,
            planningTimeZoneID: planningTimeZoneID, pollID: pollID, resultEventID: resultEventID,
            contentRevision: contentRevision, operationID: operationID, now: now)
    }
}
