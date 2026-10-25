import Foundation

extension MovieNightStore {
    /// Shares the existing persistence tail with writes, completion and ACKs.
    /// A deferred zone token is acknowledged only by the caller after this
    /// exact write/read-back returns under the original refresh authority.
    func commitMovieNightRead(pollBatch: MovieNightPollCloudBatch?, groupID: String,
                             backfillKey: String?, permit: MovieNightCompletionPermit) async throws {
        var snapshot = pollSnapshot()
        if let pollBatch { try MovieNightPollReadMerge.apply(pollBatch, groupID: groupID, to: &snapshot) }
        let candidate = snapshot
        let previous = persistenceTask
        let operation = Task { @MainActor () -> Result<MovieNightLocalPersistence.Snapshot, Error> in
            await previous?.value
            do {
                let stored = try await self.persistence.commitPollRead(candidate, backfillKey: backfillKey,
                    version: MovieNightPollBackfill.version, permit: permit)
                return .success(stored)
            } catch { return .failure(error) }
        }
        persistenceTask = Task { _ = await operation.value }
        let result = await withTaskCancellationHandler(operation: { await operation.value },
            onCancel: { permit.invalidate() })
        let receipt = try result.get()
        guard permit.isValid, !Task.isCancelled else { throw MovieNightCompletionError.superseded }
        // Whole stored snapshot includes any accepted operation ordered before
        // this read. Other domains retain their existing publication owners.
        adoptPollSnapshot(receipt)
        restorePollSeeds(receipt)
    }
}
