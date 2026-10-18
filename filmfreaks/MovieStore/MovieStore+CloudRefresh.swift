import Foundation

internal extension MovieStore {
    func loadFromCloud() async {
        guard let loader = cloudLoader, !isRefreshingFromCloud, !isRepairingMovieCache else { return }
        let requestedGroupId = currentGroupId
        let activationID = ratingGroupActivationID
        restorePendingRatings(groupId: requestedGroupId)
        let refreshRevision = ratingMergeState.revision
        let presenceRevision = moviePresenceMergeState.revision
        let localWatched = movies
        let localBacklog = backlogMovies
        let baselineKey = GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(
            groupId: requestedGroupId, suffix: "hasCloudBaseline"
        )
        let hadKnownBaseline = defaults.bool(forKey: baselineKey)
        isRefreshingFromCloud = true
        beginSync()
        defer {
            endSync()
            isRefreshingFromCloud = false
            cloudRefreshCompletion.finish()
            // An activation that occurred while this request was running needs its own request.
            if ratingGroupActivationID != activationID, automaticallyStartCloudSync, !isRepairingMovieCache {
                Task { await self.loadFromCloud() }
            }
        }

        do {
            try requireReadableMovieCache(groupId: requestedGroupId)
            // Preserve intentions which were pending when the read began, even
            // if their upload is acknowledged and removes their journal entry
            // while the remote snapshot is still in flight.
            let pendingAtStart = try resolvedMovieJournalEntries(groupId: requestedGroupId, watched: localWatched, backlog: localBacklog)
            if let restoreError = ratingRestoreErrors[groupKey(requestedGroupId)] {
                throw NSError(
                    domain: "MovieStore.RatingRestore", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: restoreError]
                )
            }
            _ = try loader.mode(forGroupId: requestedGroupId)
            if !hasDurableMovieCache(groupId: requestedGroupId) {
                // Delta tokens are meaningful only together with both local list files.
                loader.invalidateBaseline(forGroupId: requestedGroupId)
            }
            let cloudMovies = try await loader.fetchMovies(forGroupId: requestedGroupId)
            guard refreshIsCurrent(groupId: requestedGroupId, activationID: activationID) else {
                loader.discardBaseline(forGroupId: requestedGroupId)
                return
            }
            var entries = mergedMovieEntries(cloudMovies, watched: localWatched, backlog: localBacklog)
            if cloudMovies.isFullSnapshot, cloudMovies.entries.isEmpty,
               !hadKnownBaseline,
               !(localWatched + localBacklog).isEmpty {
                // Only first adoption may seed an empty remote group. A later empty snapshot
                // is a real deletion, not permission to restore the previous library.
                let bootstrapWatched = movies
                let bootstrapBacklog = backlogMovies
                try prepareInitialRatingUpload(watched: bootstrapWatched, backlog: bootstrapBacklog, groupId: requestedGroupId)
                entries = bootstrapWatched.map { CloudMovieEntry(movie: $0, isBacklog: false) }
                    + bootstrapBacklog.map { CloudMovieEntry(movie: $0, isBacklog: true) }
                let movieUploads = entries.map { entry in
                    var movie = entry.movie
                    movie.groupId = requestedGroupId
                    movie.ratings = []
                    return CloudMovieEntry(movie: movie, isBacklog: entry.isBacklog)
                }
                try await loader.uploadInitialMovies(movieUploads, forGroupId: requestedGroupId)
                guard refreshIsCurrent(groupId: requestedGroupId, activationID: activationID) else {
                    loader.discardBaseline(forGroupId: requestedGroupId)
                    return
                }
            }
            entries = overlayMovieIntents(pendingAtStart, onto: entries)
            entries = try overlayPendingMovieEntries(entries, groupId: requestedGroupId)
            let ids = Array(Set(entries.map { $0.movie.id }))
            let cloudRatings = try await loader.fetchRatings(forGroupId: requestedGroupId, movieIds: ids)
            guard refreshIsCurrent(groupId: requestedGroupId, activationID: activationID) else {
                loader.discardBaseline(forGroupId: requestedGroupId)
                return
            }
            // Re-read the active movie journal only after checking the captured activation.
            entries = overlayMovieIntents(pendingAtStart, onto: entries)
            entries = try overlayPendingMovieEntries(entries, groupId: requestedGroupId)
            entries = moviePresenceMergeState.overlay(entries, groupId: requestedGroupId, startedAt: presenceRevision)
            let rated = MovieRatingCloudMerge.applying(
                cloudRatings, to: entries.map(\.movie),
                localBaseline: localWatched + localBacklog, groupId: requestedGroupId
            )
            let protected = applyPendingRatingOverlay(
                to: rated, groupId: requestedGroupId, refreshRevision: refreshRevision
            )
            let backlogIDs = Set(entries.filter(\.isBacklog).map { $0.movie.id })
            let watched = protected.filter { !backlogIDs.contains($0.id) }
            let backlog = protected.filter { backlogIDs.contains($0.id) }
            try persistCloudBaseline(watched: watched, backlog: backlog, groupId: requestedGroupId)
            loader.commitBaseline(forGroupId: requestedGroupId)
            defaults.set(true, forKey: baselineKey)

            isApplyingCloudUpdate = true
            movies = watched
            backlogMovies = backlog
            if let name = protected.compactMap(\.groupName).first, !name.isEmpty { currentGroupName = name }
            isApplyingCloudUpdate = false
            discardRatingsForRemovedMovies(groupId: requestedGroupId, knownMovieIDs: Set(protected.map(\.id)))
            markCloudSyncSuccess(forGroupId: requestedGroupId)
            if automaticallyStartCloudSync { await migrateCastDataIfNeeded() }
        } catch {
            // A failed/partial read is never interpreted as an authoritative deletion.
            loader.discardBaseline(forGroupId: requestedGroupId)
            if refreshIsCurrent(groupId: requestedGroupId, activationID: activationID) {
                markCloudSyncFailure(error, forGroupId: requestedGroupId)
            }
        }
    }
}

private extension MovieStore {
    func hasDurableMovieCache(groupId: String?) -> Bool {
        ["movies_watched.json", "movies_backlog.json"].allSatisfy { fileName in
            let url = GroupScopedStorage.groupJSONFileURL(root: persistence.rootURL, groupId: groupId, fileName: fileName)
            return FileManager.default.fileExists(atPath: url.path)
        }
    }

    func refreshIsCurrent(groupId: String?, activationID: UUID) -> Bool {
        GroupScopedStorage.syncGroupKey(for: groupId) == GroupScopedStorage.syncGroupKey(for: currentGroupId)
            && ratingGroupActivationID == activationID
            && !isRepairingMovieCache && !Task.isCancelled
    }

    func mergedMovieEntries(
        _ snapshot: MovieStoreCloudMovieSnapshot, watched: [Movie], backlog: [Movie]
    ) -> [CloudMovieEntry] {
        if snapshot.isFullSnapshot { return snapshot.entries }
        var entries = watched.map { CloudMovieEntry(movie: $0, isBacklog: false) }
            + backlog.map { CloudMovieEntry(movie: $0, isBacklog: true) }
        let deleted = Set(snapshot.deletedMovieIDs)
        let changed = Set(snapshot.entries.map { $0.movie.id })
        entries.removeAll { deleted.contains($0.movie.id) || changed.contains($0.movie.id) }
        entries.append(contentsOf: snapshot.entries)
        return entries
    }

    func overlayPendingMovieEntries(_ entries: [CloudMovieEntry], groupId: String?) throws -> [CloudMovieEntry] {
        try overlayMovieIntents(resolvedMovieJournalEntries(groupId: groupId, watched: movies, backlog: backlogMovies), onto: entries)
    }

    func overlayMovieIntents(_ intents: [MovieCloudDirtyJournalEntry], onto entries: [CloudMovieEntry]) -> [CloudMovieEntry] {
        var result = entries
        for entry in intents {
            result.removeAll { $0.movie.id == entry.movieId }
            if entry.operation == .save, let movie = entry.movie {
                result.append(CloudMovieEntry(movie: movie, isBacklog: entry.isBacklog ?? false))
            }
        }
        return result
    }
}
