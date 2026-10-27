import Foundation

/// Frozen decision inputs. The original event is the first application baseline,
/// while explicit subsequent authorizations live in the claimed poll status.
nonisolated struct MovieNightFilmPollDecision: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let selectedMovie: MovieNightMovieRef
    let method: MovieNightFilmPollSelectionMethod
    let evaluation: MovieNightFilmPollEvaluation
    let eligibleMovieRefs: [MovieNightMovieRef]
    let eventBaseline: MovieNightEvent

    init(selectedMovie: MovieNightMovieRef, method: MovieNightFilmPollSelectionMethod,
         evaluation: MovieNightFilmPollEvaluation, eligibleMovieRefs: [MovieNightMovieRef],
         eventBaseline: MovieNightEvent) {
        schemaVersion = 1
        self.selectedMovie = selectedMovie
        self.method = method
        self.evaluation = evaluation
        self.eligibleMovieRefs = eligibleMovieRefs
        self.eventBaseline = eventBaseline
    }
}

nonisolated struct MovieNightFilmPollApplication: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let authorizationID: UUID
    let eventBaseline: MovieNightEvent
    let authorizedAt: Date
    let actorID: UUID

    init(authorizationID: UUID = UUID(), eventBaseline: MovieNightEvent,
         authorizedAt: Date = .now, actorID: UUID) {
        schemaVersion = 1
        self.authorizationID = authorizationID
        self.eventBaseline = eventBaseline
        self.authorizedAt = authorizedAt
        self.actorID = actorID
    }

    func validate(plan: MovieNightPollFinalizationPlan) throws {
        guard schemaVersion == 1, let decision = plan.filmDecision,
              eventBaseline.id == decision.eventBaseline.id,
              eventBaseline.groupId == plan.groupID,
              actorID == plan.actorID, eventBaseline.proposerUserId == actorID,
              eventBaseline.completionPayload == nil, eventBaseline.status != .cancelled,
              eventBaseline.planningIssue == nil, eventBaseline.schedulingIssue == nil,
              authorizedAt.timeIntervalSince1970.isFinite,
              try !plan.hasAppliedProof(eventBaseline) else { throw MovieNightPollError.conflict }
    }
}

nonisolated extension MovieNightFilmPollApplication {
    private enum CodingKeys: String, CodingKey { case schemaVersion, authorizationID, eventBaseline, authorizedAt, actorID }

    init(from decoder: Decoder) throws {
        try MovieNightPollFinalizationDecoding.application(MovieNightCompletionJSON(from: decoder))
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        guard schemaVersion == 1 else { throw MovieNightPollError.unreadable }
        authorizationID = try c.decode(UUID.self, forKey: .authorizationID)
        eventBaseline = try c.decode(MovieNightEvent.self, forKey: .eventBaseline)
        authorizedAt = try c.decode(Date.self, forKey: .authorizedAt)
        actorID = try c.decode(UUID.self, forKey: .actorID)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(authorizationID, forKey: .authorizationID)
        try c.encode(eventBaseline, forKey: .eventBaseline)
        try c.encode(authorizedAt, forKey: .authorizedAt)
        try c.encode(actorID, forKey: .actorID)
    }
}
