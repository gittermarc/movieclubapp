import Foundation
import CloudKit

internal extension MovieStore {
    func configureRatingSync(transport: (any RatingCloudTransport)?) {
        let transport = transport ?? CloudKitRatingTransport(
            access: CloudKitRatingRecordAccess(container: .default())
        )
        ratingSyncCoordinator = RatingCloudSyncCoordinator(
            journal: ratingJournal, transport: transport, timing: ratingTiming,
            networkIsAvailable: networkIsAvailable,
            groupIsWritable: { [weak self] groupId in
                guard let self else { return false }
                return self.cacheLoadErrors[self.groupKey(groupId)] == nil
            },
            onEvent: { [weak self] event in self?.handleRatingSyncEvent(event) },
            beforeAcknowledgement: { [weak self] mutation, outcome in
                guard let self else { throw CancellationError() }
                try self.checkpointRatingAcknowledgement(mutation, outcome: outcome)
            },
            beforeSend: { [weak self] mutation in
                guard let self else { return }
                self.ratingDeliveryContexts[mutation.id] = self.ratingWriteContext
            },
            onActivity: { [weak self] active in
                if active { self?.beginSync() } else { self?.endSync() }
            }
        )
    }

    func restoreAllPendingRatings() {
        guard ratingSyncCoordinator != nil else { return }
        var groups: [String?] = [nil, currentGroupId] + knownGroups.map { Optional($0.id) }
        do {
            groups += try ratingJournal.storedGroupIDs()
            ratingDiscoveryError = nil
        }
        catch {
            ratingDiscoveryError = error.localizedDescription
        }
        var visited = Set<String>()
        for groupId in groups where visited.insert(groupKey(groupId)).inserted {
            restorePendingRatings(groupId: groupId)
            resumePendingRatingsAfterContext(groupId: groupId)
        }
    }

    /// Restore before any cloud read. Overlay never manufactures a missing movie.
    func restorePendingRatings(groupId: String?) {
        guard let coordinator = ratingSyncCoordinator else { return }
        adoptLegacyMovieBaseline(groupId: groupId)
        let key = groupKey(groupId)
        if !restoredRatingGroups.contains(key) {
            do {
                try coordinator.restore(groupId: groupId)
                restoredRatingGroups.insert(key)
                ratingRestoreErrors.removeValue(forKey: key)
            } catch {
                ratingRestoreErrors[key] = error.localizedDescription
            }
        }
        if key == groupKey(currentGroupId) {
            let previous = isApplyingCloudUpdate
            isApplyingCloudUpdate = true
            movies = applyPendingRatingOverlay(to: movies, groupId: groupId, refreshRevision: ratingMergeState.revision)
            backlogMovies = applyPendingRatingOverlay(to: backlogMovies, groupId: groupId, refreshRevision: ratingMergeState.revision)
            isApplyingCloudUpdate = previous
        }
        refreshRatingStatus(groupId: groupId)
    }

    /// Before PR 3 lastSyncAt could only be written by Movie sync. Import that
    /// knowledge once, before any rating acknowledgement can update the date.
    private func adoptLegacyMovieBaseline(groupId: String?) {
        let migrationKey = syncKey("ratingIntegrationBaselineAdopted", groupId: groupId)
        guard !defaults.bool(forKey: migrationKey) else { return }
        if defaults.object(forKey: syncKey("lastSyncAt", groupId: groupId)) != nil {
            defaults.set(true, forKey: syncKey("hasCloudBaseline", groupId: groupId))
        }
        defaults.set(true, forKey: migrationKey)
    }

    func applyPendingRatingOverlay(
        to movies: [Movie], groupId: String?, refreshRevision: UInt64
    ) -> [Movie] {
        let pending = ratingSyncCoordinator?.pendingEntries(groupId: groupId).map(\.mutation) ?? []
        return MovieRatingCloudMerge.overlay(
            movies: movies,
            mutations: ratingMergeState.protectedMutations(
                groupId: groupId, startedAt: refreshRevision, pending: pending
            ),
            groupId: groupId
        )
    }

    /// Called for every restored group after connectivity/context recovery. Do not
    /// automatically unlock permanent permissions, conflicts or exhausted retries.
    func resumePendingRatingsAfterContext(groupId: String?) {
        restorePendingRatings(groupId: groupId)
        guard let coordinator = ratingSyncCoordinator else { return }
        for entry in coordinator.pendingEntries(groupId: groupId)
        where entry.block == .waitingForGroupContext || entry.block == .journalFailure {
            do {
                try coordinator.retryBlocked(key: entry.mutation.key, matchingMutationID: entry.mutation.id)
            } catch { ratingOperationErrors[groupKey(groupId)] = error.localizedDescription }
        }
        coordinator.requestFlush()
        refreshRatingStatus(groupId: groupId)
    }

    /// Explicit recovery entry point for settings/account recovery; conflicts stay
    /// blocked until acceptServerRating is invoked with the displayed generation.
    func retryPendingRatings(groupId: String?) {
        guard let coordinator = ratingSyncCoordinator else { return }
        for entry in coordinator.pendingEntries(groupId: groupId) where entry.block != .conflict {
            do { try coordinator.retryBlocked(key: entry.mutation.key, matchingMutationID: entry.mutation.id) }
            catch { ratingOperationErrors[groupKey(groupId)] = error.localizedDescription }
        }
        coordinator.requestFlush()
        refreshRatingStatus(groupId: groupId)
    }

    @discardableResult
    func acceptServerRating(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        let accepted = try ratingSyncCoordinator?.acceptServer(key: key, matchingMutationID: matchingMutationID) ?? false
        if accepted { ratingOperationErrors.removeValue(forKey: groupKey(key.groupId)) }
        refreshRatingStatus(groupId: key.groupId)
        return accepted
    }

    func handleRatingSyncEvent(_ event: RatingSyncEvent) {
        switch event {
        case .pendingChanged(let groupId, _):
            refreshRatingStatus(groupId: groupId)
        case .completed(let mutation, let outcome, let isCurrent):
            let activationIsCurrent = ratingDeliveryIsCurrent(mutation)
            defer { ratingDeliveryContexts.removeValue(forKey: mutation.id) }
            guard isCurrent else { return }
            if case .conflict(let serverRating) = outcome {
                // Strictly newer timestamps have an unambiguous winner. Equal or
                // missing timestamps remain blocked for explicit resolution.
                let localDate = mutation.rating?.updatedAt ?? mutation.createdAt
                if let serverDate = serverRating.updatedAt, serverDate > localDate {
                    do { try acceptServerRating(key: mutation.key, matchingMutationID: mutation.id) }
                    catch { ratingOperationErrors[groupKey(mutation.key.groupId)] = error.localizedDescription }
                }
            } else {
                ratingOperationErrors.removeValue(forKey: groupKey(mutation.key.groupId))
                defaults.set(ratingTiming.now, forKey: syncKey("lastSyncAt", groupId: mutation.key.groupId))
                if activationIsCurrent { lastCloudSyncAt = ratingTiming.now }
            }
            refreshRatingStatus(groupId: mutation.key.groupId)
        case .failed(let mutation, _, _, let isCurrent):
            if isCurrent { refreshRatingStatus(groupId: mutation.key.groupId) }
        case .persistenceFailed(let mutation, let message):
            // restore(groupId:) records its exact group in its own catch; nil here
            // does not imply whichever group happens to be visible now.
            if let mutation {
                ratingOperationErrors[groupKey(mutation.key.groupId)] = message
                refreshRatingStatus(groupId: mutation.key.groupId)
            }
        }
    }

    func ratingDeliveryIsCurrent(_ mutation: RatingCloudMutation) -> Bool {
        guard groupKey(mutation.key.groupId) == groupKey(currentGroupId) else { return false }
        return ratingDeliveryContexts[mutation.id].map { $0 == ratingWriteContext } ?? true
    }
}
