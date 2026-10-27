import Foundation

extension MovieNightStore {
    /// This result confirms local durable acceptance only. Cloud delivery is
    /// independently queued; no MovieStore write or cross-record transaction.
    func commitCompletion(_ request: MovieNightCompletionRequest,
                          isCurrent: @escaping @MainActor @Sendable () -> Bool) async throws -> MovieNightCompletionReceipt {
        await initialLoadTask?.value
        guard !finalizationBlocksTarget(groupID: request.completion.groupID, eventID: request.completion.eventID) else {
            throw MovieNightCompletionError.conflict
        }
        guard !planningBusy.contains(MovieNightEventQueueKey(groupId: request.completion.groupID,
            eventId: request.completion.eventID)) else { throw MovieNightCompletionError.conflict }
        guard !Task.isCancelled, isCurrent(), completionContextIsCurrent(request) else { throw MovieNightCompletionError.superseded }
        try validateCompletionTarget(request)
        if let issue = localPersistenceError { throw MovieNightCompletionError.persistenceUnavailable(issue) }
        completionPermits[request.requestID] = request.permit
        defer { completionPermits.removeValue(forKey: request.requestID) }
        let previous = persistenceTask
        let operation = Task { @MainActor () -> Result<MovieNightEvent, Error> in
            await previous?.value
            guard !Task.isCancelled, isCurrent(), self.completionContextIsCurrent(request) else {
                request.permit.invalidate()
                return .failure(MovieNightCompletionError.superseded)
            }
            do {
                try self.validateCompletionTarget(request)
                return .success(try await self.persistence.commitCompletion(request.completion,
                    expectedEvent: request.expectedEvent, permit: request.permit))
            } catch { return .failure(error) }
        }
        // Subsequent normal snapshots wait for the confirmed write as well.
        persistenceTask = Task { _ = await operation.value }
        let result = await withTaskCancellationHandler(operation: { await operation.value },
            onCancel: { request.permit.invalidate() })
        guard !Task.isCancelled, isCurrent(), completionContextIsCurrent(request) else { throw MovieNightCompletionError.superseded }
        try validateCompletionTarget(request)
        let event = try result.get()
        guard var events = eventsByGroup[event.groupId],
              let index = events.firstIndex(where: { $0.id == event.id }) else { throw MovieNightCompletionError.eventMissing }
        events[index] = event
        eventsByGroup[event.groupId] = events
        reminderDomainDidChange?(.localEventChanged(groupID: event.groupId, eventID: event.id))
        guard isCurrent(), completionContextIsCurrent(request) else { throw MovieNightCompletionError.superseded }
        guard let coordinator = cloudSyncCoordinator else { return .init(event: event, delivery: .localOnly) }
        let queued = coordinator.ensureCompletionQueued(event)
        guard isCurrent(), completionContextIsCurrent(request) else { throw MovieNightCompletionError.superseded }
        return .init(event: event, delivery: queued ? .queued : .pendingRetry(
            "Der Abschluss ist lokal gespeichert. Die Cloudwarteschlange muss erneut gesichert werden."))
    }

    private func completionContextIsCurrent(_ request: MovieNightCompletionRequest) -> Bool {
        activeContext == request.context && activationRevision == request.storeRevision
            && (contextProvider.map { $0() == request.context } ?? true)
    }

    private func validateCompletionTarget(_ request: MovieNightCompletionRequest) throws {
        guard let event = eventsByGroup[request.completion.groupID]?.first(where: { $0.id == request.completion.eventID }) else {
            throw MovieNightCompletionError.eventMissing
        }
        if let payload = event.completionPayload {
            guard try payload.value(eventID: event.id, groupID: event.groupId) == request.completion else {
                throw MovieNightCompletionError.conflict
            }
        } else if event != request.expectedEvent {
            throw MovieNightCompletionError.superseded
        }
    }

    func restoreCompletionSeeds(_ snapshot: MovieNightLocalPersistence.Snapshot) {
        guard let coordinator = cloudSyncCoordinator else { return }
        for events in snapshot.eventsByGroup.values {
            for event in events {
                guard let completion = event.completion,
                      snapshot.pendingCompletionIDs[completion.storageKey] == completion.completionID else { continue }
                coordinator.ensureCompletionQueued(event)
            }
        }
    }

    /// Called only within the existing context-gated refresh. A commit that
    /// linearized just before its initiating session retired remains discoverable
    /// without granting that session late publication rights.
    func mergePersistedCompletions(_ snapshot: MovieNightLocalPersistence.Snapshot, groupId: String) throws {
        var events = eventsByGroup[groupId] ?? []
        for stored in snapshot.eventsByGroup[groupId] ?? [] where stored.completionPayload != nil {
            if let index = events.firstIndex(where: { $0.id == stored.id }) {
                events[index] = try MovieNightCompletionMerge.preserving(stored, in: events[index])
            } else {
                events.append(stored)
            }
        }
        eventsByGroup[groupId] = events.sorted { $0.proposedStart < $1.proposedStart }
        restoreCompletionSeeds(snapshot)
    }

    func acknowledgeCompletion(_ event: MovieNightEvent) {
        guard let completion = event.completion else { return }
        let previous = persistenceTask
        persistenceTask = Task { @MainActor in
            await previous?.value
            // Housekeeping for an already accepted fact, not a new user action.
            // No success/error publication into a later group activation.
            try? await self.persistence.acknowledgeCompletion(eventID: event.id, groupID: event.groupId,
                completionID: completion.completionID)
        }
    }
}
