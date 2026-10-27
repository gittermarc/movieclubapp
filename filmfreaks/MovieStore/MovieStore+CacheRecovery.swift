import Foundation

internal extension MovieStore {
    var canRebuildMovieCache: Bool { cacheRecoveryLoader != nil }

    /// This path deliberately never calls refreshFromCloud, baseline bootstrap,
    /// journal restoration or a flush. Reading a repair must not send local data.
    func prepareMovieCacheRecovery() async {
        guard !isRepairingMovieCache else { return }
        guard let loader = cacheRecoveryLoader else {
            movieCacheRecoveryState = .failed(MovieCacheRecoveryStoreError.unavailable.localizedDescription)
            return
        }
        let id = UUID()
        let context = ratingWriteContext
        invalidateOptionalMovieMetadata()
        cacheRecoveryRequestID = id
        cacheRecoveryContext = context
        cacheRecoverySession = nil
        isRepairingMovieCache = true
        movieCacheRecoveryState = .loading
        cloudSyncCoordinator?.pause()
        ratingSyncCoordinator?.pause()

        do {
            // Capture intentions before draining: an in-flight ACK can remove a
            // journal entry while this request waits for the writer to settle.
            let initialMovies = try resolvedMovieJournalEntries(
                groupId: context.groupId, watched: movies, backlog: backlogMovies
            )
            let initialRatings = try ratingJournal.entries(groupId: context.groupId).map(\.mutation)
            let presenceRevision = moviePresenceMergeState.revision
            let ratingRevision = ratingMergeState.revision
            await cloudSyncCoordinator?.pauseAndDrain()
            try requireCurrentRecovery(id: id, context: context)
            await ratingSyncCoordinator?.pauseAndDrain()
            try requireCurrentRecovery(id: id, context: context)
            // An ordinary read which started earlier must finish before the
            // request-local full read. Its adoption gate rejects the old result.
            while isRefreshingFromCloud {
                try await Task.sleep(nanoseconds: 10_000_000)
                try requireCurrentRecovery(id: id, context: context)
            }
            let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.groupId)
            try requireCurrentRecovery(id: id, context: context)
            try validateRecoveryPayload(snapshot, groupId: context.groupId)
            try loader.validateRecoverySnapshot(snapshot, forGroupId: context.groupId)
            let session = MovieCacheRecoverySession(
                id: id, context: context, snapshot: snapshot,
                initialMovieIntents: initialMovies, initialRatingIntents: initialRatings,
                presenceRevision: presenceRevision, ratingRevision: ratingRevision
            )
            // Read journals again before offering an adoptable result. A corrupt
            // queue never becomes permission to overwrite a cache.
            _ = try recoveredMovieLists(session)
            cacheRecoverySession = session
            movieCacheRecoveryState = .ready(MovieCacheRecoveryPreview(
                watchedCount: snapshot.entries.filter { !$0.isBacklog }.count,
                backlogCount: snapshot.entries.filter(\.isBacklog).count,
                ratingCount: snapshot.ratings.ratingsByMovieId.values.reduce(0) { $0 + $1.count },
                pendingMovieCount: try movieDirtyJournal.entriesStrict(groupId: context.groupId).count,
                pendingRatingCount: try ratingJournal.entries(groupId: context.groupId).count
            ))
        } catch {
            guard cacheRecoveryRequestID == id else { return }
            finishMovieCacheRecovery()
            movieCacheRecoveryState = error is CancellationError ? .idle : .failed(error.localizedDescription)
        }
    }

    /// Synchronous on MainActor: selection and local mutation cannot interleave
    /// between validation, the paired disk replacement and token commit.
    func applyMovieCacheRecovery() {
        guard let session = cacheRecoverySession, let loader = cacheRecoveryLoader else { return }
        var backupDirectory: URL?
        do {
            try requireCurrentRecovery(id: session.id, context: session.context)
            let lists = try recoveredMovieLists(session)
            try loader.validateRecoverySnapshot(session.snapshot, forGroupId: session.context.groupId)
            let metadata = try movieCacheRecoveryBackupMetadata(session)
            let backup = try persistence.replaceMovieCachesForRecovery(
                watched: lists.watched, backlog: lists.backlog,
                groupId: session.context.groupId, metadata: metadata
            )
            backupDirectory = backup
            try loader.commitRecoverySnapshot(session.snapshot, forGroupId: session.context.groupId)
            defaults.set(true, forKey: syncKey("hasCloudBaseline", groupId: session.context.groupId))
            cacheLoadErrors.removeValue(forKey: groupKey(session.context.groupId))
            let previous = isApplyingCloudUpdate
            isApplyingCloudUpdate = true
            movies = lists.watched
            backlogMovies = lists.backlog
            isApplyingCloudUpdate = previous
            markCloudSyncSuccess(forGroupId: session.context.groupId)
            lastRefreshAt = nil
            // No rating work is discarded for absent movies during repair.
            // Journals and drafts retain their original durable intentions.
            finishMovieCacheRecovery()
            movieCacheRecoveryState = .completed(backupDirectory: backup)
        } catch {
            var message = error.localizedDescription
            if let persistenceError = error as? MovieCacheRecoveryPersistenceError {
                switch persistenceError {
                case .rollbackFailed, .invalidCheckpoint, .missingBackup:
                    cacheLoadErrors[groupKey(session.context.groupId)] = message
                case .backupMismatch, .newerPendingWrites:
                    break
                }
            }
            if let backupDirectory {
                do {
                    try persistence.rollbackMovieCacheRecovery(
                        backupDirectory: backupDirectory, groupId: session.context.groupId
                    )
                } catch {
                    message += " Die ursprünglichen Dateien konnten nicht vollständig zurückgesichert werden: \(error.localizedDescription)"
                    cacheLoadErrors[groupKey(session.context.groupId)] = message
                }
            }
            // Generic I/O failures can also leave a prepared transaction. Re-read
            // both files through its gate before allowing this group's writers.
            do {
                _ = try persistence.loadMoviesStrict(groupId: session.context.groupId)
                _ = try persistence.loadBacklogMoviesStrict(groupId: session.context.groupId)
            } catch {
                cacheLoadErrors[groupKey(session.context.groupId)] = error.localizedDescription
            }
            finishMovieCacheRecovery()
            movieCacheRecoveryState = .failed(message)
        }
    }

    func cancelMovieCacheRecovery() {
        guard isRepairingMovieCache || cacheRecoverySession != nil else {
            movieCacheRecoveryState = .idle
            return
        }
        finishMovieCacheRecovery()
        movieCacheRecoveryState = .idle
    }
}

private extension MovieStore {
    func requireCurrentRecovery(id: UUID, context: MovieRatingWriteContext) throws {
        try Task.checkCancellation()
        guard isRepairingMovieCache, cacheRecoveryRequestID == id,
              cacheRecoveryContext == context, ratingWriteContext == context else {
            throw MovieCacheRecoveryStoreError.contextChanged
        }
    }

    func finishMovieCacheRecovery() {
        cacheRecoveryRequestID = nil
        cacheRecoveryContext = nil
        cacheRecoverySession = nil
        isRepairingMovieCache = false
        // A damaged group stays blocked by each coordinator's group gate;
        // other groups must not remain globally paused after a failed repair.
        cloudSyncCoordinator?.resume()
        ratingSyncCoordinator?.resume()
    }

    func validateRecoveryPayload(_ snapshot: MovieCacheRecoverySnapshot, groupId: String?) throws {
        guard snapshot.ratings.isFullSnapshot,
              Set(snapshot.entries.map { $0.movie.id }).count == snapshot.entries.count else {
            throw MovieCacheRecoveryStoreError.invalidSnapshot
        }
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        guard snapshot.entries.allSatisfy({ entry in
            entry.movie.groupId == nil || GroupScopedStorage.syncGroupKey(for: entry.movie.groupId) == group
        }) else { throw MovieCacheRecoveryStoreError.invalidSnapshot }
    }

    func recoveredMovieLists(_ session: MovieCacheRecoverySession) throws -> (watched: [Movie], backlog: [Movie]) {
        let groupId = session.context.groupId
        var entries = session.snapshot.entries
        func overlay(_ intents: [MovieCloudDirtyJournalEntry]) {
            for intent in intents {
                entries.removeAll { $0.movie.id == intent.movieId }
                if intent.operation == .save, let movie = intent.movie {
                    entries.append(CloudMovieEntry(movie: movie, isBacklog: intent.isBacklog ?? false))
                }
            }
        }
        overlay(session.initialMovieIntents)
        entries = moviePresenceMergeState.overlay(entries, groupId: groupId, startedAt: session.presenceRevision)
        overlay(try resolvedMovieJournalEntries(groupId: groupId, watched: movies, backlog: backlogMovies))
        var ratings = Dictionary(session.initialRatingIntents.map { ($0.key, $0) }, uniquingKeysWith: { _, last in last })
        let current = try ratingJournal.entries(groupId: groupId).map(\.mutation)
        for mutation in ratingMergeState.protectedMutations(groupId: groupId, startedAt: session.ratingRevision, pending: current) {
            ratings[mutation.key] = mutation
        }
        let rated = MovieRatingCloudMerge.applying(
            session.snapshot.ratings, to: entries.map(\.movie), localBaseline: [], groupId: groupId
        )
        let protected = MovieRatingCloudMerge.overlay(movies: rated, mutations: Array(ratings.values), groupId: groupId)
        let backlogIDs = Set(entries.filter(\.isBacklog).map { $0.movie.id })
        return (protected.filter { !backlogIDs.contains($0.id) }, protected.filter { backlogIDs.contains($0.id) })
    }

    func movieCacheRecoveryBackupMetadata(_ session: MovieCacheRecoverySession) throws -> Data {
        var syncValues: [String: Any] = [:]
        var missingKeys: [String] = []
        for suffix in ["hasCloudBaseline", "lastSyncAt", "lastError", "pendingCount", "ratingIntegrationBaselineAdopted"] {
            let key = syncKey(suffix, groupId: session.context.groupId)
            if let value = defaults.object(forKey: key) { syncValues[key] = value }
            else { missingKeys.append(key) }
        }
        var metadata: [String: Any] = [
            "groupKey": groupKey(session.context.groupId),
            "activationID": session.context.activationID.uuidString,
            "syncValues": syncValues, "missingSyncKeys": missingKeys
        ]
        if let checkpoint = session.snapshot.checkpoint {
            metadata["cloudCheckpoint"] = try PropertyListEncoder().encode(checkpoint)
        }
        return try PropertyListSerialization.data(fromPropertyList: metadata, format: .binary, options: 0)
    }
}
