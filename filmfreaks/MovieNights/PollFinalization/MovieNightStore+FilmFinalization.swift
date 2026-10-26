import Foundation

extension MovieNightStore {
    func prepareFilmPollFinalization(poll: MovieNightPoll, optionID: UUID,
        method: MovieNightFilmPollSelectionMethod, authority: MovieNightPlanningAuthority,
        memberIDs: [UUID], actorName: String, movies: MovieStore,
        now: Date = .now) throws -> MovieNightPollFinalizationPlan {
        guard authority.isCurrent, authority.context == movies.ratingWriteContext,
              authority.context.groupId == poll.groupId, let actor = authority.actorID,
              actor == poll.creatorID, Set(memberIDs) == authority.currentMemberIDs, isLoaded,
              pollsByGroup[poll.groupId]?.filter({ $0.id == poll.id }) == [poll],
              let candidates = authority.filmCandidates,
              let event = uniqueFinalizationTarget(groupID: poll.groupId, eventID: poll.resultEventID) else {
            throw MovieNightPollError.invalidContext
        }
        try validateFilmFinalizationWorkflow(groupID: poll.groupId, eventID: event.id)
        if let saved = pollFinalizations.first(where: {
            $0.groupID == poll.groupId && $0.pollID == poll.id && !$0.isRetired
        }) {
            guard saved.plan.actorID == actor, saved.plan.selectedOptionID == optionID,
                  saved.plan.baseline == poll, saved.plan.filmDecision?.method == method,
                  !saved.targetRemoved else { throw MovieNightPollError.conflict }
            return saved.plan
        }
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: optionID,
            actorID: actor, actorName: actorName, memberIDs: Set(memberIDs),
            ballots: (pollBallotsByGroup[poll.groupId] ?? []).filter { $0.pollID == poll.id },
            candidates: candidates, event: event, method: method, now: now).canonicalized()
    }

    func uniqueFinalizationTarget(groupID: String, eventID: UUID) -> MovieNightEvent? {
        let values = (eventsByGroup[groupID] ?? []).filter { $0.id == eventID }
        return values.count == 1 ? values.first : nil
    }

    func validateFilmFinalizationWorkflow(groupID: String, eventID: UUID) throws {
        let key = MovieNightEventQueueKey(groupId: groupID, eventId: eventID)
        guard completionPermits.isEmpty, !planningBusy.contains(key),
              try (filmFinalizationIsBlocked ?? planningIsBlocked)?(groupID, eventID) != true,
              !planningRecords.contains(where: {
                  $0.groupID == groupID && $0.eventID == eventID && $0.sourceRemoved == true
              }) else { throw MovieNightPollError.conflict }
        if let pending = cloudSyncCoordinator?.pendingEventSaves[key], pending.finalizationPlan == nil {
            throw MovieNightPollError.invalidInput("Für diesen Abend ist noch eine Änderung zur Synchronisierung ausstehend. Synchronisiere zuerst und prüfe die Filmauswahl erneut.")
        }
        guard cloudSyncCoordinator?.pendingEventDeletes[key] == nil else { throw MovieNightPollError.conflict }
    }

    func validateFilmFinalizationAdmission(_ plan: MovieNightPollFinalizationPlan,
        authority: MovieNightPlanningAuthority, poll: MovieNightPoll? = nil,
        checkEvaluation: Bool = false) throws {
        guard let decision = plan.filmDecision else { return }
        guard authority.isCurrent, authority.actorID == plan.actorID,
              authority.context.groupId == plan.groupID,
              let event = uniqueFinalizationTarget(groupID: plan.groupID, eventID: plan.resultEvent.id) else {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
        if try plan.hasAppliedProof(event) { return }
        try validateFilmFinalizationWorkflow(groupID: plan.groupID, eventID: event.id)
        let application = try poll?.filmApplications().last
        try plan.validateTargetBaseline(event, application: application)
        guard let candidates = authority.filmCandidates,
              candidates.eligibleMovieIDs.contains(decision.selectedMovie.movieId) else {
            throw MovieNightPollError.conflict
        }
        if checkEvaluation {
            guard authority.currentMemberIDs == Set(plan.memberIDs) else { throw MovieNightPollError.conflict }
            let evaluation = try MovieNightFilmPollEvaluation.project(poll: plan.baseline,
                ballots: (pollBallotsByGroup[plan.groupID] ?? []).filter { $0.pollID == plan.pollID },
                currentMemberIDs: authority.currentMemberIDs, ownMemberID: plan.actorID,
                candidates: candidates)
            guard evaluation == decision.evaluation else { throw MovieNightPollFinalizationCloudError.sourceConflict }
        }
    }
}
