//
//  MovieStore+Persistence.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

import Foundation

internal extension MovieStore {

    // MARK: - Published didSet handlers

    func handleMoviesDidSet(oldValue: [Movie]) {
        optionalMetadataSources.record(oldList: oldValue, newList: movies, isBacklog: false)
        if isApplyingCloudUpdate { return }

        // Cheaper than JSON encoding (and avoids doing work twice).
        if oldValue == movies { return }
        guard canMutateMovieCache() else {
            let previous = isApplyingCloudUpdate
            isApplyingCloudUpdate = true
            movies = oldValue
            isApplyingCloudUpdate = previous
            refreshRatingStatus(groupId: currentGroupId)
            return
        }

        if !isApplyingRatingUpdate {
            do {
                // The whole list diff must be durable before it can affect
                // presence protection, the deferred cache, or a cloud batch.
                try enqueueCloudSync(newList: movies, oldList: oldValue, isBacklog: false)
            } catch {
                let previous = isApplyingCloudUpdate
                isApplyingCloudUpdate = true
                movies = oldValue
                isApplyingCloudUpdate = previous
                markCloudSyncFailure(error, forGroupId: currentGroupId)
                return
            }
            moviePresenceMergeState.record(
                oldList: oldValue, newList: movies, watched: movies,
                backlog: backlogMovies, groupId: currentGroupId
            )
        }

        persistence.saveMovies(movies, groupId: currentGroupId)
    }

    /// Loading a damaged cache must not turn it into a successful empty baseline.
    /// In particular, a rating ACK cannot erase the last recoverable movie payload.
    func loadMovieCaches(groupId: String?) {
        do {
            let watched = try persistence.loadMoviesStrict(groupId: groupId)
            let backlog = try persistence.loadBacklogMoviesStrict(groupId: groupId)
            let restored = try restoreMovieJournalBaseline(watched: watched, backlog: backlog, groupId: groupId)
            movies = restored.watched
            backlogMovies = restored.backlog
            cacheLoadErrors.removeValue(forKey: groupKey(groupId))
        } catch {
            cacheLoadErrors[groupKey(groupId)] = error.localizedDescription
            movies = []
            backlogMovies = []
        }
        refreshRatingStatus(groupId: groupId)
    }

    func handleBacklogMoviesDidSet(oldValue: [Movie]) {
        optionalMetadataSources.record(oldList: oldValue, newList: backlogMovies, isBacklog: true)
        if isApplyingCloudUpdate { return }

        if oldValue == backlogMovies { return }
        guard canMutateMovieCache() else {
            let previous = isApplyingCloudUpdate
            isApplyingCloudUpdate = true
            backlogMovies = oldValue
            isApplyingCloudUpdate = previous
            refreshRatingStatus(groupId: currentGroupId)
            return
        }

        if !isApplyingRatingUpdate {
            do {
                try enqueueCloudSync(newList: backlogMovies, oldList: oldValue, isBacklog: true)
            } catch {
                let previous = isApplyingCloudUpdate
                isApplyingCloudUpdate = true
                backlogMovies = oldValue
                isApplyingCloudUpdate = previous
                markCloudSyncFailure(error, forGroupId: currentGroupId)
                return
            }
            moviePresenceMergeState.record(
                oldList: oldValue, newList: backlogMovies, watched: movies,
                backlog: backlogMovies, groupId: currentGroupId
            )
        }

        persistence.saveBacklogMovies(backlogMovies, groupId: currentGroupId)
    }

    // MARK: - Sync meta persistence (per group)

    private func canMutateMovieCache() -> Bool {
        guard cacheLoadErrors[groupKey(currentGroupId)] == nil else { return false }
        do {
            _ = try movieDirtyJournal.entriesStrict(groupId: currentGroupId)
            return true
        } catch {
            markCloudSyncFailure(error, forGroupId: currentGroupId)
            return false
        }
    }

    /// nil always means the default context, including callbacks after a group switch.
    func groupKey(_ groupId: String?) -> String {
        GroupScopedStorage.syncGroupKey(for: groupId)
    }

    func syncKey(_ suffix: String, groupId: String?) -> String {
        GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(groupId: groupId, suffix: suffix)
    }

    func loadSyncMetaForCurrentGroup() {
        let gid = currentGroupId
        lastCloudSyncAt = defaults.object(forKey: syncKey("lastSyncAt", groupId: gid)) as? Date
        refreshRatingStatus(groupId: gid)
    }

    func applyPendingCount(_ count: Int, forGroupId groupId: String?) {
        defaults.set(count, forKey: syncKey("pendingCount", groupId: groupId))
        refreshRatingStatus(groupId: groupId)
    }

    /// A successful movie fetch clears only the movie error. Rating queue errors
    /// remain visible until the affected intention succeeds or is resolved.
    func markCloudSyncSuccess(forGroupId groupId: String?) {
        let date = ratingTiming.now
        defaults.set(date, forKey: syncKey("lastSyncAt", groupId: groupId))
        defaults.removeObject(forKey: syncKey("lastError", groupId: groupId))
        if groupKey(groupId) == groupKey(currentGroupId) { lastCloudSyncAt = date }
        refreshRatingStatus(groupId: groupId)
    }

    func markCloudSyncFailure(_ error: Error, forGroupId groupId: String?) {
        defaults.set(String(describing: error), forKey: syncKey("lastError", groupId: groupId))
        refreshRatingStatus(groupId: groupId)
    }

    func refreshRatingStatus(groupId: String?) {
        guard groupKey(groupId) == groupKey(currentGroupId) else { return }
        let entries = ratingSyncCoordinator?.pendingEntries(groupId: groupId) ?? []
        pendingRatingChangesCount = entries.count
        pendingCloudChangesCount = defaults.integer(forKey: syncKey("pendingCount", groupId: groupId)) + entries.count
        var errors: [String] = [ratingDiscoveryError, cacheLoadErrors[groupKey(groupId)], movieDirtyJournal.lastError(groupId: groupId),
                               ratingRestoreErrors[groupKey(groupId)], ratingOperationErrors[groupKey(groupId)]]
            .compactMap { $0 }
        for entry in entries {
            if entry.block == .conflict {
                errors.append("Bewertungskonflikt – Bewertung erneut bearbeiten und speichern.")
            } else if let error = entry.lastError {
                errors.append(error)
            }
        }
        lastRatingSyncError = errors.first
        let movieError = defaults.string(forKey: syncKey("lastError", groupId: groupId))
        lastCloudSyncError = [movieError, lastRatingSyncError].compactMap { $0 }
            .filter { !$0.isEmpty }.reduce(into: [String]()) { messages, message in
                if !messages.contains(message) { messages.append(message) }
            }.joined(separator: " · ")
        if lastCloudSyncError?.isEmpty == true { lastCloudSyncError = nil }
    }
}
