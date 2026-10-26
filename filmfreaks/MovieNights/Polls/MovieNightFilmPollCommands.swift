import Foundation

nonisolated extension MovieNightPollCommand {
    static func createFilmPoll(event: MovieNightEvent, creatorID: UUID, title: String, note: String? = nil,
                               options: [MovieNightPollFilmOption], source: MovieNightFilmPollSource? = nil,
                               pollID: UUID? = nil, contentRevision: UUID? = nil,
                               operationID: UUID = UUID(), now: Date = .now) throws -> MovieNightPollCommand {
        var seen: Set<UUID> = []
        let unique = options.filter { seen.insert($0.movieRef.movieId).inserted }
        let content = MovieNightFilmPollContent(contentRevision: contentRevision ?? operationID, eventID: event.id,
            originalSuggestedMovie: event.suggestedMovie, options: unique, source: source)
        try content.validate()
        try content.validateTarget(event, creatorID: creatorID, creating: true)
        let poll = MovieNightPoll(id: pollID ?? operationID, groupId: event.groupId, creatorID: creatorID, title: title,
            note: note, createdAt: now, updatedAt: now, payload: try MovieNightPollPayload(content),
            statusPayload: try MovieNightPollPayload(MovieNightPollStatusContent(status: .open)),
            resultEventID: event.id, revision: operationID)
        let command = MovieNightPollCommand(id: operationID, mutation: .create(poll))
        try command.validate(actorID: creatorID, now: now)
        return command
    }

    static func approveFilms(poll: MovieNightPoll, baseline: MovieNightPollBallot?, memberID: UUID,
                             favoriteOptionIDs: [UUID], operationID: UUID = UUID(),
                             now: Date = .now) throws -> MovieNightPollCommand {
        try filmAnswer(poll: poll, baseline: baseline, memberID: memberID,
            favoriteOptionIDs: favoriteOptionIDs, state: .submitted, operationID: operationID, now: now)
    }

    static func withdrawFilmFavorites(poll: MovieNightPoll, baseline: MovieNightPollBallot?, memberID: UUID,
                                      operationID: UUID = UUID(), now: Date = .now) throws -> MovieNightPollCommand {
        try filmAnswer(poll: poll, baseline: baseline, memberID: memberID,
            favoriteOptionIDs: [], state: .withdrawn, operationID: operationID, now: now)
    }

    private static func filmAnswer(poll: MovieNightPoll, baseline: MovieNightPollBallot?, memberID: UUID,
                                   favoriteOptionIDs: [UUID], state: MovieNightFilmPollBallotState,
                                   operationID: UUID, now: Date) throws -> MovieNightPollCommand {
        let content = try poll.filmContent()
        let favorites = Array(Set(favoriteOptionIDs)).sorted { $0.uuidString < $1.uuidString }
        let payload = MovieNightFilmPollBallotContent(contentRevision: content.contentRevision,
            favoriteOptionIDs: favorites, state: state)
        let replacement = MovieNightPollBallot(groupId: poll.groupId, pollID: poll.id, memberID: memberID,
            revision: operationID, updatedAt: now, payload: try MovieNightPollPayload(payload))
        let command = MovieNightPollCommand(id: operationID,
            mutation: .ballot(poll: poll, baseline: baseline, replacement: replacement))
        try command.validate(actorID: memberID, now: now)
        return command
    }
}
