import Foundation

/// Date-specific construction stays separate from the common persisted envelope.
nonisolated extension MovieNightPollCommand {
    static func createDatePoll(groupID: String, creatorID: UUID, title: String, note: String? = nil,
                               options: [MovieNightPollDateOption], planningTimeZoneID: String,
                               pollID: UUID = UUID(), resultEventID: UUID = UUID(),
                               contentRevision: UUID = UUID(), operationID: UUID = UUID(),
                               now: Date = .now) throws -> MovieNightPollCommand {
        let content = MovieNightDatePollContent(contentRevision: contentRevision,
            planningTimeZoneID: planningTimeZoneID, options: options)
        let poll = MovieNightPoll(id: pollID, groupId: groupID, creatorID: creatorID, title: title,
            note: note, createdAt: now, updatedAt: now, payload: try MovieNightPollPayload(content),
            statusPayload: try MovieNightPollPayload(MovieNightPollStatusContent(status: .open)),
            resultEventID: resultEventID, revision: operationID)
        let command = MovieNightPollCommand(id: operationID, mutation: .create(poll))
        try command.validate(actorID: creatorID, now: now)
        return command
    }

    static func updateInformation(baseline: MovieNightPoll, title: String, note: String?,
                                  operationID: UUID = UUID(), now: Date = .now) throws -> MovieNightPollCommand {
        var replacement = baseline
        replacement.title = title; replacement.note = note
        replacement.updatedAt = now; replacement.revision = operationID
        let command = MovieNightPollCommand(id: operationID, mutation: .update(baseline: baseline, replacement: replacement))
        try command.validate(actorID: baseline.creatorID, now: now)
        return command
    }

    static func cancel(baseline: MovieNightPoll, operationID: UUID = UUID(),
                       now: Date = .now) throws -> MovieNightPollCommand {
        var replacement = baseline
        replacement.statusPayload = try MovieNightPollPayload(MovieNightPollStatusContent(status: .cancelled))
        replacement.updatedAt = now; replacement.revision = operationID
        let command = MovieNightPollCommand(id: operationID, mutation: .update(baseline: baseline, replacement: replacement))
        try command.validate(actorID: baseline.creatorID, now: now)
        return command
    }

    static func answer(poll: MovieNightPoll, baseline: MovieNightPollBallot?, memberID: UUID,
                       answers: [MovieNightPollAnswer], operationID: UUID = UUID(),
                       now: Date = .now) throws -> MovieNightPollCommand {
        let content = try poll.dateContent()
        let ordered = answers.sorted { $0.optionID.uuidString < $1.optionID.uuidString }
        let payload = MovieNightDatePollBallotContent(contentRevision: content.contentRevision, answers: ordered)
        let replacement = MovieNightPollBallot(groupId: poll.groupId, pollID: poll.id, memberID: memberID,
            revision: operationID, updatedAt: now, payload: try MovieNightPollPayload(payload))
        let command = MovieNightPollCommand(id: operationID,
            mutation: .ballot(poll: poll, baseline: baseline, replacement: replacement))
        try command.validate(actorID: memberID, now: now)
        return command
    }
}
