import Foundation

extension MovieNightCloudSyncCoordinator {
    /// The result uses the existing event slot, journal and flush. The marker
    /// keeps it out of the ordinary upsert transport until finalization is ACKed.
    @discardableResult
    func ensureFinalizationQueued(_ plan: MovieNightPollFinalizationPlan) -> Bool {
        let key = MovieNightEventQueueKey(groupId: plan.groupID, eventId: plan.resultEvent.id)
        if let pending = pendingEventSaves[key], pending.finalizationPlan == plan,
           pending.event == plan.resultEvent, pending.planningRecords.isEmpty, pendingEventDeletes[key] == nil { return true }
        do {
            guard pendingEventDeletes[key] == nil else { throw MovieNightPollError.conflict }
            let token = UUID()
            _ = try dirtyJournal.recordFinalization(plan, token: token)
            pendingEventSaves[key] = PendingEventSave(groupId: plan.groupID,
                event: plan.resultEvent, token: token, finalizationPlan: plan)
            publishPendingCount(for: plan.groupID)
            scheduleFlush()
            return true
        } catch { batchDidFail(error, plan.groupID); return false }
    }

    func sendFinalizations(from snapshot: GroupSnapshot, groupID: String) async throws -> GroupSnapshot {
        var ordinary = snapshot
        for (key, sent) in snapshot.eventSaves {
            guard let plan = sent.finalizationPlan else { continue }
            ordinary.eventSaves.removeValue(forKey: key)
            guard plan.groupID == groupID, sent.groupId == groupID,
                  sent.event == plan.resultEvent, sent.planningRecords.isEmpty,
                  sent.planningCreation == nil else { throw MovieNightPollError.unreadable }
            let identity = MovieNightPollOperationKey(groupID: groupID, operationID: plan.operationID)
            guard !blockedFinalizations.contains(identity) else { continue }
            activeFinalization = identity
            guard let admit = finalizationAdmission, let acknowledge = finalizationDidSync,
                  let writer = finalizationTransport ?? (cloudStore as? any MovieNightPollFinalizationCloudWriting) else {
                throw MovieNightPollError.invalidContext
            }
            let authority = try await admit(plan)
            let source = try authority.bindFinalization(plan)
            let isCurrent: @MainActor () -> Bool = { [weak self] in
                authority.isCurrent && !source.isRetired && !Task.isCancelled && self?.pendingEventSaves[key]?.token == sent.token
                    && self?.pendingEventSaves[key]?.finalizationPlan == plan
                    && self?.pendingEventDeletes[key] == nil
            }
            guard isCurrent() else { throw MovieNightPollError.invalidContext }
            if finalizationIsConfirmed?(plan) == true {
                try removePendingEntries(from: GroupSnapshot(items: [.eventSave(key, sent)]))
                publishPendingCount(for: groupID)
                activeFinalization = nil
                continue
            }
            let resolved = try await writer.deliverFinalization(plan, isCurrent: isCurrent)
            guard isCurrent() else { throw MovieNightPollError.invalidContext }
            // Local final-poll read-back precedes removal of the transport token.
            try await acknowledge(plan, resolved, authority)
            guard isCurrent() else { throw MovieNightPollError.invalidContext }
            try removePendingEntries(from: GroupSnapshot(items: [.eventSave(key, sent)]))
            publishPendingCount(for: groupID)
            activeFinalization = nil
        }
        return ordinary
    }

    func recordFinalizationDeliveryFailure(_ error: Error) {
        guard let identity = activeFinalization else { return }
        finalizationRetryCounts[identity, default: 0] += 1
        if error is MovieNightPollError || error is MovieNightPlanningError || error is MovieNightPollFinalizationCloudError ||
            finalizationRetryCounts[identity, default: 0] >= 3 {
            blockedFinalizations.insert(identity)
        }
        activeFinalization = nil
    }
}

extension MovieNightCloudSyncCoordinator.GroupSnapshot {
    func excludingFinalizations(_ blocked: Set<MovieNightPollOperationKey>) -> Self {
        var copy = self
        copy.eventSaves = eventSaves.filter { _, value in
            guard let plan = value.finalizationPlan else { return true }
            return !blocked.contains(MovieNightPollOperationKey(groupID: plan.groupID, operationID: plan.operationID))
        }
        return copy
    }
}
