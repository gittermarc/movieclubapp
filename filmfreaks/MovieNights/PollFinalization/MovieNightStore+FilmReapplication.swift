import Foundation
import CloudKit

extension MovieNightStore {
    /// The explicit new baseline authorizes only the already bound film and
    /// target. Staged identity survives failed cloud acknowledgements/restart.
    func reapplyFilmPollFinalization(_ original: MovieNightPollFinalizationPlan,
        baseline: MovieNightEvent, authority: MovieNightPlanningAuthority) async -> MovieNightPollOutcome {
        do {
            let plan = try original.canonicalized()
            try await authorizeFilmReapplication(plan, baseline: baseline, authority: authority)
            guard authority.isCurrent else { return .invalidContext }
            return await finalizePoll(plan, authority: authority)
        } catch {
            guard authority.isCurrent, !Task.isCancelled else { return .invalidContext }
            switch error {
            case let failure as CKError where failure.code == .permissionFailure: return .permissionDenied
            case MovieNightPlanningError.permissionDenied, MovieNightPollError.permissionDenied: return .permissionDenied
            case MovieNightPlanningError.invalidContext, MovieNightPollError.invalidContext,
                 MovieNightCompletionError.superseded: return .invalidContext
            case MovieNightPollError.conflict, MovieNightPollError.unreadable,
                 is MovieNightPollFinalizationCloudError: return .conflict(error.localizedDescription)
            default: return .storageFailure("Die erneute Zulassung bleibt zur Prüfung erhalten. Synchronisiere und prüfe denselben Auftrag erneut.")
            }
        }
    }

    private func authorizeFilmReapplication(_ plan: MovieNightPollFinalizationPlan,
        baseline: MovieNightEvent, authority: MovieNightPlanningAuthority) async throws {
        guard plan.isFilm, authority.isCurrent, authority.actorID == plan.actorID,
              authority.context.groupId == plan.groupID, isLoaded,
              let poll = pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
              try poll.finalizationPlan() == plan else {
            throw MovieNightPollError.conflict
        }
        let key = MovieNightPollIdentity.pollRecordName(groupID: plan.groupID, pollID: plan.pollID)
        let eventKey = MovieNightEventQueueKey(groupId: plan.groupID, eventId: plan.resultEvent.id)
        guard !pollBusy.contains(key), !filmPollWrites.values.contains(eventKey) else { throw MovieNightPollError.conflict }
        pollBusy.insert(key); pollPermits[key] = authority.permit
        filmPollWrites[plan.operationID] = eventKey
        defer {
            pollBusy.remove(key); pollPermits.removeValue(forKey: key)
            filmPollWrites.removeValue(forKey: plan.operationID)
        }
        let source = try authority.bindFinalization(plan)
        let saved = try await finalizationPatch(authority: authority) {
            let snapshot = try await self.persistence.loadConfirmed()
            guard let record = snapshot.pollFinalizations.first(where: { $0.plan == plan && !$0.isRetired }) else {
                throw MovieNightPollError.conflict
            }
            return .init(record: record, snapshot: snapshot)
        }
        guard authority.isCurrent, !source.isRetired else { throw MovieNightPollError.invalidContext }
        let pending = saved.record.pendingFilmApplication
        let application = try pending ?? MovieNightPollCanonical.value(MovieNightFilmPollApplication(
            eventBaseline: baseline, actorID: plan.actorID))
        if pending == nil {
            guard uniqueFinalizationTarget(groupID: plan.groupID, eventID: plan.resultEvent.id) == baseline,
                  try poll.status() == .claimed, try !plan.hasAppliedProof(baseline),
                  let decision = plan.filmDecision,
                  authority.filmCandidates?.eligibleMovieIDs.contains(decision.selectedMovie.movieId) == true else {
                throw MovieNightPollError.conflict
            }
            try validateFilmFinalizationWorkflow(groupID: plan.groupID, eventID: baseline.id)
        }
        try await authority.verifyAccess()
        guard authority.isCurrent, !source.isRetired else { throw MovieNightPollError.invalidContext }
        if pending == nil {
            let staged = try await finalizationPatch(authority: authority) {
                try await self.persistence.stageFilmApplication(plan, application: application, permit: authority.permit)
            }
            guard authority.isCurrent, !source.isRetired else { throw MovieNightPollError.invalidContext }
            publishFinalization(staged, lease: source)
        }
        let authorized: MovieNightPoll
        if let cloud = pollFinalizationCloud {
            authorized = try await cloud.authorizeFilmApplication(plan, application: application,
                isCurrent: { authority.isCurrent && !source.isRetired && !Task.isCancelled })
        } else {
            guard cloudSyncCoordinator == nil else { throw MovieNightPollError.invalidContext }
            var applications = try poll.filmApplications()
            if !applications.contains(application) { applications.append(application) }
            authorized = try plan.applicationPoll(filmApplications: applications,
                deliveryAttemptID: poll.finalizationDeliveryAttemptID())
        }
        guard authority.isCurrent, !source.isRetired else { throw MovieNightPollError.invalidContext }
        try await authority.verifyAccess()
        let receipt = try await finalizationPatch(authority: authority) {
            try await self.persistence.authorizeFilmApplication(plan, poll: authorized, permit: authority.permit)
        }
        guard authority.isCurrent, !source.isRetired else { throw MovieNightPollError.invalidContext }
        publishFinalization(receipt, lease: source)
    }
}
