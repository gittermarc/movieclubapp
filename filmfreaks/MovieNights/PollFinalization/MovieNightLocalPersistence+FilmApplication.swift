import Foundation

extension MovieNightLocalPersistence {
    /// Reauthorization is itself a durable intention before its conditional
    /// poll write. A retry or restart uses this exact authorization identity.
    func stageFilmApplication(_ original: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication, permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            let application = try MovieNightPollCanonical.value(application)
            try application.validate(plan: plan)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = try finalizationIndex(plan, in: snapshot),
                  snapshot.pollFinalizations[index].phase == .claimed,
                  !snapshot.pollFinalizations[index].targetRemoved else { throw MovieNightPollError.conflict }
            if let pending = snapshot.pollFinalizations[index].pendingFilmApplication {
                guard pending == application else { throw MovieNightPollError.conflict }
                // Re-reading the original accepted intent grants no new target
                // mutation. Its cloud ACK can be checked after later changes.
                return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
            }
            guard
                  let poll = snapshot.pollFinalizations[index].poll,
                  try poll.status() == .claimed,
                  let event = snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }),
                  snapshot.pendingCompletionIDs[MovieNightCompletion.storageKey(eventID: event.id, groupID: plan.groupID)] == nil else {
                throw MovieNightPollError.conflict
            }
            try plan.validateTargetBaseline(event, application: application)
            snapshot.pollFinalizations[index].pendingFilmApplication = application
            try snapshot.pollFinalizations[index].validate()
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    /// Only the exact returned appended authorization clears its staged intent.
    /// An older acknowledgement cannot retire a newer authorization.
    func authorizeFilmApplication(_ original: MovieNightPollFinalizationPlan,
        poll originalPoll: MovieNightPoll, permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            let poll = try MovieNightPollCanonical.value(originalPoll)
            let status = try poll.status()
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = try finalizationIndex(plan, in: snapshot),
                  snapshot.pollFinalizations[index].phase == .claimed,
                  !snapshot.pollFinalizations[index].targetRemoved,
                  try poll.finalizationPlan() == plan,
                  (status == .claimed || status == .resolved) else { throw MovieNightPollError.conflict }
            let applications = try poll.filmApplications()
            let previous = try snapshot.pollFinalizations[index].poll?.filmApplications() ?? []
            guard applications.starts(with: previous), let latest = applications.last else { throw MovieNightPollError.conflict }
            if let pending = snapshot.pollFinalizations[index].pendingFilmApplication {
                guard latest == pending else { throw MovieNightPollError.conflict }
            }
            // This status is already accepted by the conditional cloud claim.
            // Preserve it even when the target has changed since staging; the
            // subsequent event boundary performs the fresh baseline check.
            snapshot.pollFinalizations[index].poll = poll
            snapshot.pollFinalizations[index].pendingFilmApplication = nil
            replaceFinalizationPoll(poll, in: &snapshot)
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    func commitFilmFinalizationEvent(_ plan: MovieNightPollFinalizationPlan, index: Int,
        snapshot original: Snapshot, cloudPending: Bool) throws -> FinalizationReceipt {
        var snapshot = original
        var events = snapshot.eventsByGroup[plan.groupID] ?? []
        guard let decision = plan.filmDecision,
              let eventIndex = events.firstIndex(where: { $0.id == plan.resultEvent.id }),
              snapshot.pollFinalizations[index].pendingFilmApplication == nil,
              let poll = snapshot.pollFinalizations[index].poll else { throw MovieNightPollError.conflict }
        let event = events[eventIndex]
        let alreadyApplied = try plan.hasAppliedProof(event)
        if !alreadyApplied {
            guard snapshot.pendingCompletionIDs[MovieNightCompletion.storageKey(eventID: event.id, groupID: plan.groupID)] == nil else {
                throw MovieNightPollError.conflict
            }
        }
        let application = try poll.filmApplications().last
        let patched = try plan.patchedTarget(event, application: application)
        if cloudPending, !alreadyApplied {
            // The conditional event save belongs to the existing cloud outbox.
            // A locally calculated result is not server application evidence.
            // Keep the current target intact until exact server proof is read.
            snapshot.pollFinalizations[index].cloudPending = true
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
        events[eventIndex] = patched
        snapshot.eventsByGroup[plan.groupID] = events
        if snapshot.pollFinalizations[index].phase < .eventCommitted {
            snapshot.pollFinalizations[index].phase = .eventCommitted
            snapshot.pollFinalizations[index].cloudPending = cloudPending
        }
        if !alreadyApplied {
            let change = MovieNightEventChange(operationID: plan.operationID, baseline: event,
                suggestedMovie: .set(decision.selectedMovie), requestedAt: application?.authorizedAt ?? plan.requestedAt)
            var activity = MovieNightActivityEvent(id: plan.operationID, groupId: plan.groupID,
                kind: .statusChanged, createdAt: change.requestedAt, eventId: event.id,
                eventStart: event.proposedStart, actorUserId: plan.actorID, actorName: plan.actorName,
                decision: nil, newStatus: nil, note: plan.filmDecision?.method.title)
            if event.suggestedMovie != patched.suggestedMovie {
                activity.editPayload = try MovieNightPlanningPayload(MovieNightEditActivity(change: change, result: patched))
            }
            var activities = snapshot.activityByGroup[plan.groupID] ?? []
            if !activities.contains(where: { $0.id == activity.id }) { activities.append(activity) }
            snapshot.activityByGroup[plan.groupID] = Array(activities.suffix(200))
        }
        try writeVerified(snapshot)
        return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
    }

    /// Called only with an actual original-route server read. Publication of a
    /// proof is delayed until that record demonstrates the exact operation.
    func confirmFilmFinalizationTarget(_ original: MovieNightPollFinalizationPlan,
        event originalEvent: MovieNightEvent, permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            let event = try MovieNightPollCanonical.value(originalEvent)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard plan.isFilm, try plan.hasAppliedProof(event),
                  let index = try finalizationIndex(plan, in: snapshot),
                  snapshot.pollFinalizations[index].phase >= .claimed,
                  !snapshot.pollFinalizations[index].targetRemoved,
                  snapshot.pollFinalizations[index].pendingFilmApplication == nil,
                  let groupEvents = snapshot.eventsByGroup[plan.groupID],
                  let eventIndex = groupEvents.firstIndex(where: { $0.id == event.id }) else {
                throw MovieNightPollError.conflict
            }
            let current = groupEvents[eventIndex]
            // A later accepted local edit carrying the historical proof must
            // not be reverted by an acknowledgement of the earlier commit.
            if try !plan.hasAppliedProof(current) {
                guard let poll = snapshot.pollFinalizations[index].poll else { throw MovieNightPollError.conflict }
                let application = try poll.filmApplications().last
                try plan.validateTargetBaseline(current, application: application)
                let baseline = application?.eventBaseline ?? plan.filmDecision?.eventBaseline
                var accepted = event
                if current.note != baseline?.note {
                    accepted.note = current.note
                    let currentState = try current.planningState()
                    if let actualState = try event.planningState() {
                        accepted.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
                            term: actualState.term, operationID: currentState?.operationID ?? actualState.operationID,
                            movieRevisionID: actualState.effectiveMovieRevisionID,
                            filmSelectionOperations: actualState.filmSelectionOperations ?? []))
                        accepted.updatedAt = current.updatedAt
                    }
                }
                snapshot.eventsByGroup[plan.groupID]?[eventIndex] = accepted
            }
            if snapshot.pollFinalizations[index].phase < .eventCommitted {
                snapshot.pollFinalizations[index].phase = .eventCommitted
            }
            snapshot.pollFinalizations[index].cloudPending = true
            try appendFilmFinalizationActivity(plan, event: event, snapshot: &snapshot)
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    private func appendFilmFinalizationActivity(_ plan: MovieNightPollFinalizationPlan,
        event: MovieNightEvent, snapshot: inout Snapshot) throws {
        guard let decision = plan.filmDecision else { throw MovieNightPollError.conflict }
        var activities = snapshot.activityByGroup[plan.groupID] ?? []
        guard !activities.contains(where: { $0.id == plan.operationID }) else { return }
        guard let poll = snapshot.pollFinalizations.first(where: { $0.plan == plan })?.poll else { throw MovieNightPollError.conflict }
        let application = try poll.filmApplications().last
        let baseline = application?.eventBaseline ?? decision.eventBaseline
        let appliedAt = application?.authorizedAt ?? plan.requestedAt
        let appliedEvent = try plan.patchedTarget(baseline, application: application)
        let change = MovieNightEventChange(operationID: plan.operationID, baseline: baseline,
            suggestedMovie: .set(decision.selectedMovie), requestedAt: appliedAt)
        var activity = MovieNightActivityEvent(id: plan.operationID, groupId: plan.groupID,
            kind: .statusChanged, createdAt: appliedAt, eventId: event.id,
            eventStart: baseline.proposedStart, actorUserId: plan.actorID,
            actorName: plan.actorName, decision: nil, newStatus: nil, note: decision.method.title)
        if baseline.suggestedMovie != decision.selectedMovie {
            activity.editPayload = try MovieNightPlanningPayload(MovieNightEditActivity(change: change, result: appliedEvent))
        }
        activities.append(activity)
        snapshot.activityByGroup[plan.groupID] = Array(activities.suffix(200))
    }
}
