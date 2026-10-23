import Foundation

extension MovieNightCloudSyncCoordinator {
    /// Merge exact durable seeds into the existing queues. Unrelated records,
    /// completion payloads and in-flight ACK tokens retain their owners.
    func ensurePlanningQueued(_ records: [MovieNightPlanningRecord]) {
        blockedPlanningOperations.formUnion(records.filter { $0.sourceRemoved == true }.map(\.id))
        let events = Dictionary(grouping: records.filter { $0.cloudPending && $0.event != nil }) {
            MovieNightEventQueueKey(groupId: $0.groupID, eventId: $0.eventID)
        }
        for (key, chain) in events {
            do {
                let ids = Set(chain.map(\.id))
                if let current = pendingEventSaves[key], ids.isSubset(of: Set(current.planningRecords.map(\.id))),
                   chain.allSatisfy({ incoming in current.planningRecords.contains {
                       $0.id == incoming.id && $0.sourceRemoved == incoming.sourceRemoved
                   } }) { continue }
                guard pendingEventDeletes[key] == nil else { throw MovieNightPlanningError.conflict }
                let token = UUID()
                let entry = try dirtyJournal.recordPlanningEvents(chain, token: token)
                guard let event = entry.event else { throw MovieNightPlanningError.unreadable }
                pendingEventSaves[key] = PendingEventSave(groupId: key.groupId, event: event, token: token,
                    planningRecords: entry.planningRecords ?? [], planningCreation: entry.planningCreation)
                publishPendingCount(for: key.groupId)
            } catch { batchDidFail(error, key.groupId) }
        }
        // Input is durable acceptance order. The newest own answer supersedes
        // the earlier prefix while preserving every exact ACK receipt ID.
        for record in records where record.cloudPending && record.response != nil {
            guard let response = record.response else { continue }
            let key = responseQueueKey(groupID: record.groupID, responseID: response.id)
            if pendingResponseSaves[key]?.planningRecords.contains(where: {
                $0.id == record.id && $0.sourceRemoved == record.sourceRemoved
            }) == true { continue }
            do {
                guard pendingResponseDeletes[key] == nil else { throw MovieNightPlanningError.conflict }
                let token = UUID()
                let entry = try dirtyJournal.recordPlanningResponse(record, token: token)
                pendingResponseSaves[key] = PendingResponseSave(groupId: record.groupID, response: response,
                    token: token, planningRecords: entry.planningRecords ?? [])
                // A newly admitted own answer explicitly supersedes this own
                // response prefix; unrelated blocked content patches stay paused.
                blockedPlanningOperations.subtract((entry.planningRecords ?? []).filter { $0.sourceRemoved != true }.map(\.id))
                publishPendingCount(for: record.groupID)
            } catch { batchDidFail(error, record.groupID) }
        }
        scheduleFlush()
    }
}
