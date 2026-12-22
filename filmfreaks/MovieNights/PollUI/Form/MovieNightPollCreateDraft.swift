import Foundation

/// An unsaved poll is transient UI input, never a second domain collection.
nonisolated struct MovieNightPollCreateDraft: Equatable, Sendable {
    var invitation = MovieNightPollInvitationInput()
    var suggestedTitle: String { MovieNightPollInvitation.dateSuggestion(for: options) }
    var effectiveInvitation: MovieNightPollInvitation { invitation.effective(suggestion: suggestedTitle) }

    let planningTimeZoneID: String
    private(set) var options: [MovieNightPollOptionDraft] = []
    private(set) var sharedTime = MovieNightPollStartTime.standard

    init(planningTimeZoneID: String = MovieNightPollLocalTime.defaultZoneID) {
        self.planningTimeZoneID = planningTimeZoneID
    }

    var hasChanges: Bool {
        invitation.hasChanges || !options.isEmpty || sharedTime != .standard
    }

    var counts: [MovieNightPollDay: Int] {
        options.reduce(into: [:]) { $0[$1.day, default: 0] += 1 }
    }

    mutating func removeOption(id: UUID) {
        options.removeAll { $0.id == id }
    }

    /// Check the entire proposed change before committing any part. An expired
    /// unrelated entry can still be corrected separately before publication.
    mutating func apply(_ change: MovieNightPollTimeChange, now: Date,
                        occurrences: [MovieNightPollDay: MovieNightPollTimeOccurrence] = [:]) throws {
        var next = options
        var shared = sharedTime
        switch change {
        case .add(let day, let individual):
            let time = individual ?? shared
            guard next.count < MovieNightPollLimits.maximumOptions else {
                throw MovieNightPollDayIssue(day: day, time: time,
                    reason: "Du hast schon zwölf Termine. Entferne zuerst einen davon.")
            }
            guard individual != nil || !next.contains(where: { $0.day == day && $0.isShared }) else {
                throw MovieNightPollDayIssue(day: day, time: time,
                    reason: "Die gemeinsame Zeit ist schon ausgewählt. Füge eine Einzelzeit hinzu.")
            }
            next.append(try MovieNightPollOptionDraft(id: UUID(), day: day, time: time,
                isShared: individual == nil, occurrence: occurrences[day], zoneID: planningTimeZoneID, now: now))
        case .change(let id, let time, let useShared):
            guard let index = next.firstIndex(where: { $0.id == id }) else {
                throw MovieNightPollError.invalidContext
            }
            let day = next[index].day
            if useShared {
                guard time == shared else { throw MovieNightPollError.invalidContext }
                guard !next.contains(where: { $0.day == day && $0.isShared && $0.id != id }) else {
                    throw MovieNightPollDayIssue(day: day, time: time,
                        reason: "Die gemeinsame Zeit ist schon ausgewählt. Behalte eine Einzelzeit oder entferne sie.")
                }
            }
            next[index] = try MovieNightPollOptionDraft(id: id, day: day, time: time, isShared: useShared,
                occurrence: occurrences[day], zoneID: planningTimeZoneID, now: now)
        case .shared(let time):
            guard (0..<24).contains(time.hour), (0..<60).contains(time.minute) else {
                throw MovieNightPollError.invalidInput("Wähle eine Uhrzeit zwischen 00:00 und 23:59 Uhr.")
            }
            shared = time
            for (index, option) in options.enumerated() where option.isShared {
                next[index] = try MovieNightPollOptionDraft(id: option.id, day: option.day,
                    time: time, isShared: true, occurrence: occurrences[option.day],
                    zoneID: planningTimeZoneID, now: now)
            }
        }

        next.sort { $0.value.utcMinute < $1.value.utcMinute }
        for (lhs, rhs) in zip(next, next.dropFirst()) where lhs.value.utcMinute == rhs.value.utcMinute {
            let candidates = try lhs.day.at(lhs.time).candidates(in: planningTimeZoneID)
            throw MovieNightPollDayIssue(day: lhs.day, time: lhs.time,
                reason: "Diese Zeit ist schon ausgewählt. Wähle einen anderen Zeitpunkt.", candidates: candidates)
        }
        options = next
        sharedTime = shared
    }

    /// Validate the form without repeatedly encoding and decoding a poll in the view.
    func validatedContent(revision: UUID, at now: Date) throws -> MovieNightDatePollContent {
        try effectiveInvitation.validate()
        guard options.count >= MovieNightPollLimits.minimumOptions,
              options.count <= MovieNightPollLimits.maximumOptions else {
            throw MovieNightPollError.invalidInput("Lege zwei bis zwölf Terminoptionen an.")
        }
        let resolved = options.map(\.value)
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
        let text = effectiveInvitation
        return try MovieNightPollCommand.createDatePoll(groupID: groupID, creatorID: creatorID,
            title: text.title, note: text.note, options: content.options,
            planningTimeZoneID: planningTimeZoneID, pollID: pollID, resultEventID: resultEventID,
            contentRevision: contentRevision, operationID: operationID, now: now)
    }
}

nonisolated enum MovieNightPollTimeChange: Equatable, Sendable {
    case add(MovieNightPollDay, individual: MovieNightPollStartTime? = nil)
    case change(UUID, MovieNightPollStartTime, useShared: Bool = false)
    case shared(MovieNightPollStartTime)
}
