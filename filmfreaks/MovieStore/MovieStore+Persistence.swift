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
        if isApplyingCloudUpdate { return }

        // Cheaper than JSON encoding (and avoids doing work twice).
        if oldValue == movies { return }

        if !isApplyingRatingUpdate {
            moviePresenceMergeState.record(
                oldList: oldValue, newList: movies, watched: movies,
                backlog: backlogMovies, groupId: currentGroupId
            )
        }

        persistence.saveMovies(movies, groupId: currentGroupId)

        // Ratings live in separate CloudKit records (MovieRating). Rating-only edits must not
        // trigger movie diff work (O(n) dictionaries + filters) on the MainActor.
        if cloudStore != nil, !isApplyingRatingUpdate {
            enqueueCloudSync(newList: movies, oldList: oldValue, isBacklog: false)
        }
    }

    /// Loading a damaged cache must not turn it into a successful empty baseline.
    /// In particular, a rating ACK cannot erase the last recoverable movie payload.
    func loadMovieCaches(groupId: String?) {
        do {
            let watched = try persistence.loadMoviesStrict(groupId: groupId)
            let backlog = try persistence.loadBacklogMoviesStrict(groupId: groupId)
            let restored = restoreMovieJournalBaseline(watched: watched, backlog: backlog, groupId: groupId)
            movies = restored.watched
            backlogMovies = restored.backlog
            cacheLoadErrors.removeValue(forKey: groupKey(groupId))
        } catch {
            cacheLoadErrors[groupKey(groupId)] = error.localizedDescription
            movies = []
            backlogMovies = []
        }
    }

    func handleBacklogMoviesDidSet(oldValue: [Movie]) {
        if isApplyingCloudUpdate { return }

        if oldValue == backlogMovies { return }

        if !isApplyingRatingUpdate {
            moviePresenceMergeState.record(
                oldList: oldValue, newList: backlogMovies, watched: movies,
                backlog: backlogMovies, groupId: currentGroupId
            )
        }

        persistence.saveBacklogMovies(backlogMovies, groupId: currentGroupId)

        if cloudStore != nil, !isApplyingRatingUpdate {
            enqueueCloudSync(newList: backlogMovies, oldList: oldValue, isBacklog: true)
        }
    }

    // MARK: - Sync meta persistence (per group)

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
        var errors: [String] = [ratingDiscoveryError, cacheLoadErrors[groupKey(groupId)],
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
