//
//  MovieStore+CloudSync.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

import Foundation
import Combine

internal extension MovieStore {

    // MARK: - Setup

    func configureCloudSyncIfNeeded(useCloud: Bool) {
        guard useCloud, let cloudStore = self.cloudStore, automaticallyStartCloudSync else { return }

        cloudSyncCoordinator = MovieCloudSyncCoordinator(
            cloudStore: cloudStore,
            contextProvider: { [weak self] in
                self?.ratingWriteContext ?? MovieRatingWriteContext(groupId: nil, activationID: UUID())
            },
            beginSync: { [weak self] in self?.beginSync() },
            endSync: { [weak self] in self?.endSync() },
            networkIsAvailable: networkIsAvailable,
            groupIsWritable: { [weak self] groupId in
                guard let self else { return false }
                return self.cacheLoadErrors[self.groupKey(groupId)] == nil
            },
            pendingCountDidChange: { [weak self] count, groupId in
                self?.applyPendingCount(count, forGroupId: groupId)
            },
            batchDidSucceed: { [weak self] groupId in
                self?.markCloudSyncSuccess(forGroupId: groupId)
            },
            batchDidFail: { [weak self] error, groupId in
                self?.markCloudSyncFailure(error, forGroupId: groupId)
            },
            dirtyJournal: movieDirtyJournal
        )

        // Load initial sync meta (now that we have currentGroupId).
        loadSyncMetaForCurrentGroup()
        restorePendingMovieCloudWritesForCurrentGroup()

        if automaticallyLoadInitialCloudData {
            Task { await self.loadFromCloud() }
        }
    }

    func setupGroupContextRetryHandling() {
        groupContextCancellable = NotificationCenter.default.publisher(for: .groupContextDidUpsert)
            .compactMap { $0.userInfo?["groupId"] as? String }
            .sink { [weak self] groupId in
                guard let self else { return }
                Task { @MainActor in
                    self.handleGroupContextUpsert(groupId: groupId)
                }
            }
    }

    func setupNetworkReconnectHandling() {
        // Seed with current state so we only react to *transitions*.
        lastNetworkConnected = NetworkMonitor.shared.isConnected

        networkCancellable = NetworkMonitor.shared.$isConnected
            .removeDuplicates()
            .sink { [weak self] connected in
                guard let self else { return }

                Task { @MainActor in
                    let wasConnected = self.lastNetworkConnected
                    self.lastNetworkConnected = connected

                    // Only flush on offline → online.
                    guard connected, !wasConnected else { return }
                    self.flushPendingCloudChanges()
                }
            }
    }

    // MARK: - Public Refresh

    /// Lädt Movies/Ratings der aktuellen Gruppe erneut aus CloudKit.
    ///
    /// Wird genutzt für:
    /// - App kommt wieder in den Vordergrund
    /// - Pull-to-Refresh
    /// - manuelles Sync
    func refreshFromCloud(force: Bool = false, waitForCurrentRefresh: Bool = false) async {
        if let performAppRefresh {
            await performAppRefresh(ratingWriteContext, force || waitForCurrentRefresh)
            return
        }
        guard cloudLoader != nil, !isRepairingMovieCache else { return }
        flushPendingCloudChanges()
        let requestedContext = ratingWriteContext
        let requestedRuntimeID = cloudRefreshRuntimeID
        if isRefreshingFromCloud, !waitForCurrentRefresh { return }
        while isRefreshingFromCloud {
            guard await cloudRefreshCompletion.wait(), ratingWriteContext == requestedContext,
                  cloudRefreshRuntimeID == requestedRuntimeID else { return }
        }
        guard !Task.isCancelled else { return }

        if !force, let last = lastRefreshAt, Date().timeIntervalSince(last) < minRefreshInterval {
            return
        }
        lastRefreshAt = Date()

        await loadFromCloud()
    }

    /// Triggers an immediate upload attempt for any queued local changes.
    /// Useful when the device just came back online.
    func flushPendingCloudChanges() {
        guard !isRepairingMovieCache, cacheLoadErrors[groupKey(currentGroupId)] == nil else { return }
        cloudSyncCoordinator?.flushImmediately()
        restoreAllPendingRatings()
        ratingSyncCoordinator?.requestFlush()
    }

    func restorePendingMovieCloudWritesForCurrentGroup() {
        guard cacheLoadErrors[groupKey(currentGroupId)] == nil else { return }
        cloudSyncCoordinator?.restorePendingChangesFromJournal(
            watchedMovies: movies,
            backlogMovies: backlogMovies
        )
    }

    // MARK: - Change propagation into CloudSyncCoordinator

    func enqueueCloudSync(newList: [Movie], oldList: [Movie], isBacklog: Bool) throws {
        if isApplyingCloudUpdate { return }

        let oldById = Dictionary(uniqueKeysWithValues: oldList.map { ($0.id, $0) })
        let newById = Dictionary(uniqueKeysWithValues: newList.map { ($0.id, $0) })

        let removedIDs = Set(oldById.keys).subtracting(Set(newById.keys))
        let changedMovies: [Movie] = newList.filter { movie in
            guard let oldMovie = oldById[movie.id] else { return true }
            return !moviesEqualIgnoringRatings(oldMovie, movie)
        }
        if let coordinator = cloudSyncCoordinator {
            try coordinator.queueChanges(saves: changedMovies.map { ($0, isBacklog) }, deleteIDs: Array(removedIDs))
        } else {
            // Local-only recovery may still own an interrupted transfer save.
            // Later edits/deletions must supersede it rather than be overwritten
            // by its payload on restart. Do not create queues for unrelated edits.
            let recovering = Set(try movieDirtyJournal.entriesStrict(groupId: currentGroupId).map(\.movieId))
            _ = try movieDirtyJournal.recordChanges(
                saves: changedMovies.filter { recovering.contains($0.id) }.map { ($0, isBacklog) },
                deleteIDs: Array(removedIDs.intersection(recovering)), groupId: currentGroupId)
        }
    }

    func applyRatingChanges(
        to movie: Movie,
        changedByMovieId: [UUID: [Rating]],
        deletedRatingIndex: RatingDeleteKeyIndex
    ) -> Movie {
        var copy = movie

        if let incoming = changedByMovieId[copy.id] {
            copy.ratings = mergeRatings(existing: copy.ratings, incoming: incoming)
        }

        if !deletedRatingIndex.isEmpty {
            copy.ratings = deletedRatingIndex.removingDeletedRatings(
                from: copy.ratings,
                movieId: copy.id,
                reviewerKey: reviewerKey
            )
        }

        return copy
    }
}

internal extension MovieStore {

    func handleGroupContextUpsert(groupId: String) {
        guard !isRepairingMovieCache else { return }
        guard let normalized = CloudKitRouting.normalizedGroupId(groupId) else { return }
        resumePendingRatingsAfterContext(groupId: normalized)
        guard let current = CloudKitRouting.normalizedGroupId(currentGroupId) else { return }
        guard normalized == current else { return }

        // Only relevant for UUID-like groupIds.
        guard CloudKitRouting.requiresGroupContext(for: normalized) else { return }
        guard GroupContextStore.context(forGroupId: normalized) != nil else { return }

        // Throttle duplicate upserts (group list refresh may upsert multiple times).
        let now = Date()
        if let last = lastGroupContextRetryAtByGroup[normalized], now.timeIntervalSince(last) < minGroupContextRetryInterval {
            return
        }
        lastGroupContextRetryAtByGroup[normalized] = now

        // If routing just became available, try to push pending writes and then fetch deltas.
        flushPendingCloudChanges()
        if let requestAppRefresh {
            requestAppRefresh()
        } else if automaticallyStartCloudSync, automaticallyLoadInitialCloudData {
            let context = ratingWriteContext
            Task {
                guard self.ratingWriteContext == context else { return }
                await self.refreshFromCloud(force: true)
            }
        }
    }

    // MARK: - Sync state helpers

    func beginSync() {
        syncCount += 1
        if !isSyncing { isSyncing = true }
    }

    func endSync() {
        syncCount = max(0, syncCount - 1)
        let shouldSync = syncCount > 0
        if isSyncing != shouldSync { isSyncing = shouldSync }
    }

    /// Für Cloud-Sync vergleichen wir Movies **ohne** Ratings, weil Ratings separat in CloudKit liegen.
    func moviesEqualIgnoringRatings(_ a: Movie, _ b: Movie) -> Bool {
        var aa = a
        var bb = b
        aa.ratings = []
        bb.ratings = []
        return aa == bb
    }
}
