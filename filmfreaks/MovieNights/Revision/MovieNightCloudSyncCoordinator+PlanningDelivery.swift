import Foundation

extension MovieNightCloudSyncCoordinator {
    /// Re-admit each original actor independently. Another member's pending
    /// work neither gains fallback rights nor prevents this member's valid work.
    func sendPlanning(from snapshot: GroupSnapshot, groupID: String) async throws -> GroupSnapshot {
        var ordinary = snapshot
        for (key, sent) in snapshot.eventSaves where !sent.planningRecords.isEmpty {
            ordinary.eventSaves.removeValue(forKey: key)
            activePlanningOperationIDs = Set(sent.planningRecords.map(\.id))
            guard let authority = try await deliveryAuthority(sent.planningRecords, groupID: groupID) else {
                activePlanningOperationIDs.removeAll(); continue
            }
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try await cloudStore.savePlanningChanges(sent.planningRecords, finalEvent: sent.event, creation: sent.planningCreation,
                isCurrent: { authority.isCurrent })
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try await sendPlanningActivities(sent.planningRecords, authority: authority, groupID: groupID)
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try removePendingEntries(from: GroupSnapshot(items: [.eventSave(key, sent)]))
            publishPendingCount(for: groupID)
            activePlanningOperationIDs.removeAll()
        }
        for (key, sent) in snapshot.responseSaves where !sent.planningRecords.isEmpty {
            ordinary.responseSaves.removeValue(forKey: key)
            activePlanningOperationIDs = Set(sent.planningRecords.map(\.id))
            guard let authority = try await deliveryAuthority(sent.planningRecords, groupID: groupID) else {
                activePlanningOperationIDs.removeAll(); continue
            }
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try await cloudStore.modifyBatch(groupId: groupID, saveEvents: [], deleteEventIDs: [],
                saveResponses: [sent.response], deleteResponses: [], saveActivity: [],
                deleteActivityIDs: [], savePresets: [], deletePresetIDs: [])
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try await sendPlanningActivities(sent.planningRecords, authority: authority, groupID: groupID)
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try removePendingEntries(from: GroupSnapshot(items: [.responseSave(key, sent)]))
            publishPendingCount(for: groupID)
            activePlanningOperationIDs.removeAll()
        }
        return ordinary
    }

    private func deliveryAuthority(_ records: [MovieNightPlanningRecord], groupID: String) async throws -> MovieNightPlanningAuthority? {
        do {
            guard records.allSatisfy({ $0.sourceRemoved != true }) else { throw MovieNightPlanningError.invalidContext }
            guard let planningAdmission else { throw MovieNightPlanningError.invalidContext }
            let authority = try await planningAdmission(records)
            guard authority.isCurrent, authority.context.groupId == groupID,
                  records.allSatisfy({ $0.groupID == groupID && $0.actorID == authority.actorID }) else {
                throw MovieNightPlanningError.invalidContext
            }
            return authority
        } catch MovieNightPlanningError.invalidContext {
            blockedPlanningOperations.formUnion(records.map(\.id))
            batchDidFail(MovieNightPlanningError.invalidContext, groupID)
            return nil
        } catch MovieNightPlanningError.permissionDenied {
            blockedPlanningOperations.formUnion(records.map(\.id))
            batchDidFail(MovieNightPlanningError.permissionDenied, groupID)
            return nil
        }
    }

    private func sendPlanningActivities(_ records: [MovieNightPlanningRecord], authority: MovieNightPlanningAuthority,
                                        groupID: String) async throws {
        let activities = records.compactMap(\.activity)
        for chunk in MovieNightCloudKitModificationBatcher.chunks(items: activities,
            maxItemsPerBatch: MovieNightCloudKitModificationBatcher.defaultMaxItemsPerBatch) {
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            try await cloudStore.modifyBatch(groupId: groupID, saveEvents: [], deleteEventIDs: [],
                saveResponses: [], deleteResponses: [], saveActivity: chunk, deleteActivityIDs: [],
                savePresets: [], deletePresetIDs: [])
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
        }
    }
}

extension MovieNightCloudSyncCoordinator.GroupSnapshot {
    func excludingPlanning(_ blocked: Set<UUID>) -> Self {
        var copy = self
        copy.eventSaves = eventSaves.filter { $0.value.planningRecords.allSatisfy { !blocked.contains($0.id) } }
        copy.responseSaves = responseSaves.filter { $0.value.planningRecords.allSatisfy { !blocked.contains($0.id) } }
        return copy
    }
}
