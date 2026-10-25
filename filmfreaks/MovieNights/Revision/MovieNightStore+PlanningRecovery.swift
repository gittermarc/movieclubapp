import Foundation

extension MovieNightStore {
    func restorePlanningSeeds(_ snapshot: MovieNightLocalPersistence.Snapshot) {
        adoptPlanningRecords(snapshot.planningRecords)
        cloudSyncCoordinator?.ensurePlanningQueued(planningRecords)
    }

    func acknowledgePlanning(_ ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        let previous = persistenceTask
        persistenceTask = Task { @MainActor in
            await previous?.value
            do {
                try await self.persistence.acknowledgePlanning(operationIDs: ids)
                for index in self.planningRecords.indices where ids.contains(self.planningRecords[index].id) {
                    self.planningRecords[index].cloudPending = false
                }
                for record in self.planningRecords where ids.contains(record.id) {
                    if !self.planningRecords.contains(where: { $0.groupID == record.groupID && $0.eventID == record.eventID && $0.cloudPending }) {
                        self.planningIssuesByEvent.removeValue(forKey: MovieNightEventQueueKey(groupId: record.groupID, eventId: record.eventID))
                    }
                }
            } catch {
                // The snapshot seed remains retryable; no false cloud receipt.
                for record in self.planningRecords where ids.contains(record.id) {
                    self.lastCloudSyncErrorByGroup[record.groupID] = error.localizedDescription
                }
            }
        }
    }

    /// Pending local work wins over a read racing the transport. Remote
    /// completion is still merged independently and cannot be hidden by a patch.
    func overlayPendingPlanning(groupID: String) {
        var events = eventsByGroup[groupID] ?? []
        var responses = responsesByGroup[groupID] ?? []
        let relevant = planningRecords.filter { $0.groupID == groupID }
        let latestEvents = Dictionary(grouping: relevant.filter { $0.event != nil }, by: \.eventID)
        for (id, chain) in latestEvents {
            guard let latest = chain.last, latest.cloudPending, latest.sourceRemoved != true,
                  let pending = latest.event else { continue }
            if let index = events.firstIndex(where: { $0.id == id }) {
                if let issue = events[index].schedulingIssue {
                    planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupID, eventId: id)] = issue
                    continue
                }
                if events[index].completionPayload != nil {
                    planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupID, eventId: id)] = MovieNightPlanningError.conflict.localizedDescription
                    continue
                }
                do { events[index] = try MovieNightCompletionMerge.preserving(events[index], in: pending) }
                catch { planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupID, eventId: id)] = error.localizedDescription }
            } else { events.append(pending) }
        }
        let latestResponses = Dictionary(grouping: relevant.filter { $0.response != nil }, by: { $0.response!.id })
        for (id, chain) in latestResponses {
            guard let latest = chain.last, latest.cloudPending, let response = latest.response else { continue }
            responses.removeAll { $0.id == id }
            responses.append(response)
        }
        eventsByGroup[groupID] = events.sorted { $0.proposedStart < $1.proposedStart }
        responsesByGroup[groupID] = responses
    }
}
