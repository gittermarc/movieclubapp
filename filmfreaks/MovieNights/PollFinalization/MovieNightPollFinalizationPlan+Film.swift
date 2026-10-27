import Foundation

nonisolated extension MovieNightPollFinalizationPlan {
    init(baseline: MovieNightPoll, selectedOptionID: UUID, actorID: UUID, actorName: String,
         memberIDs: Set<UUID>, ballots: [MovieNightPollBallot], candidates: MovieNightFilmPollCandidates,
         event: MovieNightEvent, method: MovieNightFilmPollSelectionMethod,
         operationID: UUID = UUID(), now: Date = .now) throws {
        let poll = try MovieNightPollCanonical.value(baseline)
        let event = try MovieNightPollCanonical.value(event)
        let ballots = try MovieNightPollCanonical.value(ballots)
        guard try poll.status() == .open, poll.creatorID == actorID,
              memberIDs.contains(actorID), candidates.groupID == poll.groupId else { throw MovieNightPollError.permissionDenied }
        try MovieNightFilmPollEventEligibility.validate(poll, event: event, actorID: actorID, creating: true)
        let content = try poll.filmContent()
        let evaluation = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: ballots,
            currentMemberIDs: memberIDs, ownMemberID: actorID, candidates: candidates)
        try MovieNightFilmPollDecisionPool(evaluation: evaluation).validate(optionID: selectedOptionID, method: method)
        guard let selected = content.options.first(where: { $0.id == selectedOptionID }),
              let actual = candidates.eligibleRefs.first(where: { $0.movieId == selected.movieRef.movieId }) else {
            throw MovieNightPollError.conflict
        }
        let optionMovieIDs = Set(content.options.map { $0.movieRef.movieId })
        let frozenRefs = candidates.eligibleRefs.filter { optionMovieIDs.contains($0.movieId) }
        let milliseconds = try MovieNightTermIdentity.milliseconds(now)
        let instant = Date(timeIntervalSince1970: Double(milliseconds) / 1_000)
        schemaVersion = 2
        self.operationID = operationID
        self.baseline = poll
        self.selectedOptionID = selectedOptionID
        self.actorID = actorID
        self.actorName = actorName
        requestedAt = instant
        self.memberIDs = memberIDs.sorted { $0.uuidString < $1.uuidString }
        self.ballots = ballots
        self.evaluation = nil
        filmDecision = .init(selectedMovie: actual, method: method, evaluation: evaluation,
            eligibleMovieRefs: frozenRefs, eventBaseline: event)
        resultEvent = try Self.makeFilmEvent(event, selectedMovie: actual,
            operationID: operationID, requestedAt: instant)
        try validate()
    }

    func validateFilm() throws {
        guard schemaVersion == 2, evaluation == nil, let decision = filmDecision,
              decision.schemaVersion == 1, baseline.creatorID == actorID,
              try baseline.status() == .open, Set(memberIDs).count == memberIDs.count,
              memberIDs.contains(actorID), requestedAt.timeIntervalSince1970.isFinite else {
            throw MovieNightPollError.unreadable
        }
        try MovieNightFilmPollEventEligibility.validate(baseline, event: decision.eventBaseline,
            actorID: actorID, creating: true)
        let candidates = try MovieNightFilmPollCandidates(groupID: groupID,
            frozenCounts: decision.evaluation.options, eligibleRefs: decision.eligibleMovieRefs)
        let expected = try MovieNightFilmPollEvaluation.project(poll: baseline, ballots: ballots,
            currentMemberIDs: Set(memberIDs), ownMemberID: actorID, candidates: candidates)
        try MovieNightFilmPollDecisionPool(evaluation: expected).validate(optionID: selectedOptionID, method: decision.method)
        guard decision.evaluation == expected,
              let selected = expected.options.first(where: { $0.option.id == selectedOptionID }),
              selected.option.movieRef.movieId == decision.selectedMovie.movieId,
              decision.eligibleMovieRefs.contains(decision.selectedMovie),
              try !hasAppliedProof(decision.eventBaseline),
              resultEvent == (try Self.makeFilmEvent(decision.eventBaseline, selectedMovie: decision.selectedMovie,
                operationID: operationID, requestedAt: requestedAt)) else { throw MovieNightPollError.unreadable }
    }

    func hasAppliedProof(_ event: MovieNightEvent) throws -> Bool {
        guard event.id == resultEvent.id, event.groupId == groupID else { return false }
        return try event.planningState()?.filmSelectionOperations?.contains(operationID) == true
    }

    /// Untouched notes may merge. Term, movie revision (including A→B→A),
    /// cancellation, completion and the explicit scheduling fact must match.
    func validateTargetBaseline(_ current: MovieNightEvent,
                                application: MovieNightFilmPollApplication? = nil) throws {
        guard let decision = filmDecision else {
            guard current == resultEvent else { throw MovieNightPollError.conflict }
            return
        }
        if let application { try application.validate(plan: self) }
        let expected = application?.eventBaseline ?? decision.eventBaseline
        let currentState = try current.planningState()
        let baselineState = try expected.planningState()
        guard current.id == expected.id, current.groupId == expected.groupId,
              current.proposerUserId == actorID, current.proposerName == expected.proposerName,
              current.status == expected.status, current.status != .cancelled,
              current.completionPayload == nil, current.schedulingIssue == nil,
              current.schedulingPayload == expected.schedulingPayload,
              current.suggestedMovie == expected.suggestedMovie,
              currentState?.effectiveMovieRevisionID == baselineState?.effectiveMovieRevisionID,
              (currentState?.filmSelectionOperations ?? []) == (baselineState?.filmSelectionOperations ?? []),
              try current.termIdentity() == expected.termIdentity(),
              try MovieNightTermIdentity.milliseconds(current.createdAt) == MovieNightTermIdentity.milliseconds(expected.createdAt) else {
            throw MovieNightPollError.conflict
        }
    }

    /// A historical application proof acknowledges the original commit even if
    /// someone subsequently selected a different film. It never replays a write.
    func patchedTarget(_ current: MovieNightEvent,
                       application: MovieNightFilmPollApplication? = nil) throws -> MovieNightEvent {
        guard let decision = filmDecision else { return resultEvent }
        if try hasAppliedProof(current) { return current }
        try validateTargetBaseline(current, application: application)
        return try Self.makeFilmEvent(current, selectedMovie: decision.selectedMovie,
            operationID: operationID, requestedAt: application?.authorizedAt ?? requestedAt)
    }

    private static func makeFilmEvent(_ event: MovieNightEvent, selectedMovie: MovieNightMovieRef,
                                      operationID: UUID, requestedAt: Date) throws -> MovieNightEvent {
        let prior = try event.planningState()
        var proofs = prior?.filmSelectionOperations ?? []
        guard !proofs.contains(operationID) else { return event }
        proofs.append(operationID)
        var next = try MovieNightEventChange(operationID: operationID, baseline: event,
            suggestedMovie: .set(selectedMovie), requestedAt: requestedAt).apply(to: event, actorID: event.proposerUserId)
        next.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(term: event.termIdentity(),
            operationID: operationID, movieRevisionID: operationID, filmSelectionOperations: proofs))
        next.updatedAt = requestedAt
        return next
    }
}
