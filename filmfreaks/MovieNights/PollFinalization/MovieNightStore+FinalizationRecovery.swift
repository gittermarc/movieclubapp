import Foundation

extension MovieNightStore {
    func acknowledgePollFinalization(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        authority: MovieNightPlanningAuthority) async throws {
        guard authority.isCurrent, authority.context.groupId == plan.groupID,
              authority.actorID == plan.actorID else { throw MovieNightPollError.invalidContext }
        if plan.isFilm {
            guard let cloud = pollFinalizationCloud else { throw MovieNightPollError.invalidContext }
            try await authority.verifyAccess()
            let target = try await cloud.readFilmFinalizationTarget(plan,
                isCurrent: { authority.isCurrent && !Task.isCancelled })
            guard authority.isCurrent, try plan.hasAppliedProof(target) else { throw MovieNightPollError.conflict }
            let imported = try await finalizationPatch(authority: authority) {
                try await self.persistence.confirmFilmFinalizationTarget(plan, event: target, permit: authority.permit)
            }
            guard authority.isCurrent else { throw MovieNightPollError.invalidContext }
            publishFinalization(imported, lease: authority.finalizationSource)
            let activity = imported.snapshot.activityByGroup[plan.groupID]?.first { $0.id == plan.operationID }
            guard cloudSyncCoordinator?.ensureFinalizationQueued(plan, activity: activity) == true else {
                throw MovieNightPollError.storage
            }
        }
        let receipt = try await finalizationPatch(authority: authority) {
            _ = try await self.persistence.finishFinalization(plan, poll: poll, permit: authority.permit)
            guard authority.isCurrent else { throw MovieNightPollError.invalidContext }
            guard let ack = try await self.persistence.acknowledgeFinalizationEvent(groupID: plan.groupID,
                operationID: plan.operationID) else { throw MovieNightPollError.conflict }
            return ack
        }
        guard authority.isCurrent else { throw MovieNightPollError.invalidContext }
        publishFinalization(receipt)
    }

    /// Called only by the existing successful app refresh. This adopts remote
    /// claims without choosing a group, profile or issuing another domain read.
    func resumePollFinalizations(context: MovieRatingWriteContext,
        authority: MovieNightPlanningAuthority) async {
        guard authority.isCurrent, authority.context == context, let group = context.groupId,
              let actor = authority.actorID else { return }
        await initialLoadTask?.value
        guard authority.isCurrent, isLoaded else { return }
        var plans: [MovieNightPollFinalizationPlan] = []
        // A real immutable server winner takes priority over a different local
        // unclaimed intent. The actor retires only that losing intent as audit.
        for poll in pollsByGroup[group] ?? [] {
            guard let plan = try? poll.finalizationPlan(), plan.actorID == actor,
                  !plans.contains(where: { $0.pollID == plan.pollID }),
                  !pollFinalizations.contains(where: { $0.groupID == group && $0.pollID == plan.pollID && $0.phase == .resolved && !$0.isRetired }) else { continue }
            plans.append(plan)
        }
        for record in pollFinalizations where record.groupID == group && record.plan.actorID == actor && record.phase != .resolved && !record.isRetired {
            if !record.targetRemoved, !plans.contains(where: { $0.pollID == record.pollID }) {
                plans.append(record.plan)
            }
        }
        for plan in plans {
            guard authority.isCurrent else { return }
            let outcome = await finalizePoll(plan, authority: authority)
            guard authority.isCurrent else { return }
            switch outcome {
            case .confirmed, .acceptedPendingSync, .unchanged: break
            default: pollIssuesByGroup[group] = outcome.message
            }
        }
    }

    func finalizationBlocksTarget(groupID: String, eventID: UUID) -> Bool {
        if cloudSyncCoordinator?.pendingEventSaves[MovieNightEventQueueKey(groupId: groupID, eventId: eventID)]?.finalizationPlan != nil {
            return true
        }
        return pollFinalizations.contains { $0.groupID == groupID && $0.plan.resultEvent.id == eventID && !$0.isRetired
            && $0.phase >= .claimed && ($0.phase != .resolved || $0.cloudPending) }
    }
}
