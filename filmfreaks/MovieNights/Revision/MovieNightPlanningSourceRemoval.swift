import Foundation

extension MovieNightLocalPersistence {
    /// A confirmed cloud tombstone is ordered behind any just-linearized local
    /// receipt, even if its MainActor publication has not resumed yet.
    func recordPlanningSourceRemoval(groupID: String, eventID: UUID) throws -> Snapshot {
        var snapshot = try loadConfirmed()
        var changed = false
        for index in snapshot.planningRecords.indices
            where snapshot.planningRecords[index].groupID == groupID && snapshot.planningRecords[index].eventID == eventID {
            if snapshot.planningRecords[index].sourceRemoved != true {
                snapshot.planningRecords[index].sourceRemoved = true
                changed = true
            }
        }
        let before = snapshot.eventsByGroup[groupID]?.count
        snapshot.eventsByGroup[groupID]?.removeAll { $0.id == eventID && $0.completionPayload == nil }
        changed = changed || before != snapshot.eventsByGroup[groupID]?.count
        if changed { try writeVerified(snapshot) }
        return snapshot
    }
}

extension MovieNightStore {
    func recordPlanningSourceRemoval(groupID: String, eventID: UUID) {
        let key = MovieNightEventQueueKey(groupId: groupID, eventId: eventID)
        planningPermits[key]?.invalidate()
        for index in planningRecords.indices where planningRecords[index].groupID == groupID && planningRecords[index].eventID == eventID {
            planningRecords[index].sourceRemoved = true
            cloudSyncCoordinator?.blockedPlanningOperations.insert(planningRecords[index].id)
        }
        let previous = persistenceTask
        let context = activeContext
        let revision = activationRevision
        persistenceTask = Task { @MainActor in
            await previous?.value
            do {
                let snapshot = try await persistence.recordPlanningSourceRemoval(groupID: groupID, eventID: eventID)
                adoptPlanningRecords(snapshot.planningRecords)
                for record in snapshot.planningRecords where record.groupID == groupID && record.eventID == eventID {
                    if record.cloudPending, activeContext == context, activationRevision == revision {
                        planningIssuesByEvent[key] = MovieNightPlanningError.conflict.localizedDescription
                    }
                }
                cloudSyncCoordinator?.ensurePlanningQueued(planningRecords)
            } catch {
                guard activeContext == context, activationRevision == revision else { return }
                markCloudSyncFailure(error, forGroupId: groupID)
            }
        }
    }
}
