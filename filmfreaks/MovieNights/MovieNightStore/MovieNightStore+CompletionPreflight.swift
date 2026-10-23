import Foundation

extension MovieNightStore {
    /// Check the actual durable Event before the other store's first mutation.
    /// This is read-only and joins the existing persistence tail, not a refresh.
    @discardableResult
    func confirmCompletionBase(_ request: MovieNightCompletionRequest,
                               isCurrent: @escaping @MainActor @Sendable () -> Bool) async throws -> MovieNightLocalPersistence.Snapshot {
        await initialLoadTask?.value
        await persistenceTask?.value
        guard !planningBusy.contains(MovieNightEventQueueKey(groupId: request.completion.groupID,
            eventId: request.completion.eventID)) else { throw MovieNightCompletionError.conflict }
        guard isCurrent(), activeContext == request.context,
              activationRevision == request.storeRevision else { throw MovieNightCompletionError.superseded }
        let snapshot = try await persistence.loadConfirmed()
        guard isCurrent(), activeContext == request.context,
              activationRevision == request.storeRevision else { throw MovieNightCompletionError.superseded }
        guard let event = snapshot.eventsByGroup[request.completion.groupID]?.first(where: { $0.id == request.completion.eventID }) else {
            throw MovieNightCompletionError.eventMissing
        }
        if event.completionPayload != nil {
            guard event.completion == request.completion else { throw MovieNightCompletionError.conflict }
        } else {
            guard try MovieNightCompletionEventRevision.matches(event, request.expectedEvent) else {
                throw MovieNightCompletionWorkflowError.eventChanged
            }
        }
        localPersistenceError = nil
        return snapshot
    }
}
