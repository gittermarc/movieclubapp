import Foundation

internal extension MovieStore {
    /// Persist the acknowledged authoritative payload before removing its journal.
    /// Inactive groups use their own strict cache, never the current group's arrays.
    func checkpointRatingAcknowledgement(_ mutation: RatingCloudMutation, outcome: RatingCloudOutcome) throws {
        let groupId = mutation.key.groupId
        try requireReadableMovieCache(groupId: groupId)
        let isActive = groupKey(groupId) == groupKey(currentGroupId)
        let watched: [Movie]
        let backlog: [Movie]
        if isActive {
            watched = movies
            backlog = backlogMovies
        } else {
            let cachedWatched = try persistence.loadMoviesStrict(groupId: groupId)
            let cachedBacklog = try persistence.loadBacklogMoviesStrict(groupId: groupId)
            let restored = restoreMovieJournalBaseline(watched: cachedWatched, backlog: cachedBacklog, groupId: groupId)
            watched = restored.watched
            backlog = restored.backlog
        }
        let rating: Rating?
        switch outcome {
        case .applied(let server): rating = server ?? mutation.rating
        case .deleted: rating = nil
        case .conflict(let server): rating = server
        }
        let authoritative = RatingCloudMutation(
            id: mutation.id, key: mutation.key, operation: rating == nil ? .delete : .upsert,
            rating: rating, createdAt: mutation.createdAt
        )
        let updatedWatched = MovieRatingCloudMerge.overlay(movies: watched, mutations: [authoritative], groupId: groupId)
        let updatedBacklog = MovieRatingCloudMerge.overlay(movies: backlog, mutations: [authoritative], groupId: groupId)
        try persistCloudBaseline(watched: updatedWatched, backlog: updatedBacklog, groupId: groupId)
        ratingMergeState.recordServerRating(rating, for: mutation.key)
        if isActive {
            let previous = isApplyingCloudUpdate
            isApplyingCloudUpdate = true
            movies = updatedWatched
            backlogMovies = updatedBacklog
            isApplyingCloudUpdate = previous
        }
    }

    func persistCloudBaseline(watched: [Movie], backlog: [Movie], groupId: String?) throws {
        try requireReadableMovieCache(groupId: groupId)
        try persistence.saveMoviesImmediately(watched, groupId: groupId)
        try persistence.saveBacklogMoviesImmediately(backlog, groupId: groupId)
    }

    func requireReadableMovieCache(groupId: String?) throws {
        if let error = cacheLoadErrors[groupKey(groupId)] {
            throw NSError(domain: "MovieStore.Cache", code: 1, userInfo: [NSLocalizedDescriptionKey: error])
        }
    }

    /// Once the movie's absence is durable, rating work may be cancelled. A late
    /// in-flight completion is generation-checked by the coordinator and cannot
    /// reinsert a Movie (rating overlays only ever modify existing movies).
    func discardRatingsForRemovedMovies(groupId: String?, knownMovieIDs: Set<UUID>) {
        guard let coordinator = ratingSyncCoordinator else { return }
        for entry in coordinator.pendingEntries(groupId: groupId)
        where !knownMovieIDs.contains(entry.mutation.key.movieId) {
            do {
                try coordinator.discard(key: entry.mutation.key, matchingMutationID: entry.mutation.id)
            } catch { ratingOperationErrors[groupKey(groupId)] = error.localizedDescription }
        }
        refreshRatingStatus(groupId: groupId)
    }

    /// Only the first bootstrap of an empty remote library migrates embedded
    /// ratings. Existing intentions, especially tombstones, always win.
    func prepareInitialRatingUpload(watched: [Movie], backlog: [Movie], groupId: String?) throws {
        guard let coordinator = ratingSyncCoordinator else { return }
        restorePendingRatings(groupId: groupId)
        if let error = ratingRestoreErrors[groupKey(groupId)] {
            throw NSError(domain: "MovieStore.RatingRestore", code: 1, userInfo: [NSLocalizedDescriptionKey: error])
        }
        var keys = Set(coordinator.pendingEntries(groupId: groupId).map { $0.mutation.key })
        // Commit the movie baseline before queueing its legacy rating payloads.
        try persistCloudBaseline(watched: watched, backlog: backlog, groupId: groupId)
        for movie in watched + backlog {
            for rating in movie.ratings {
                let mutation = try RatingMutationFactory.makeUpsert(
                    rating: rating, movieId: movie.id, groupId: groupId, now: ratingTiming.now
                )
                if keys.insert(mutation.key).inserted {
                    try coordinator.enqueue(mutation)
                    ratingMergeState.record(mutation)
                }
            }
        }
    }
}
