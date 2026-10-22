import Foundation

internal extension MovieStore {
    /// No suspension between validation, durable Movie save and publication.
    /// Suppress the two independent didSet diffs: this is one save with the same
    /// UUID and isBacklog=false, never a Movie or Rating delete.
    func commitCompletionMovie(_ intent: MovieNightCompletionIntent,
                               context: MovieRatingWriteContext) throws {
        let plan = intent.moviePlan
        guard let id = plan.movieID else { return }
        let source = try completionMovieSource(id: id, context: context)
        let pending = try movieDirtyJournal.entriesStrict(groupId: context.groupId).first { $0.movieId == id }
        guard pending?.operation != .delete else { throw MovieNightCompletionWorkflowError.sourceChanged }
        let fingerprint = try MovieNightCompletionMoviePlan.fingerprint(source.movie)
        if !source.isBacklog {
            // Link existing watched entries verbatim, including an unknown date.
            // A prior interrupted transfer is recognizable without recreating it.
            guard fingerprint == plan.watchedFingerprint else { throw MovieNightCompletionWorkflowError.sourceChanged }
            if let pending, plan.kind == .transfer,
               pending.token != intent.transferToken && pending.token != plan.sourceJournalToken {
                throw MovieNightCompletionWorkflowError.sourceChanged
            }
            try checkpointCompletionMovieCaches()
            if plan.kind == .transfer { try finishCompletionMovieQueue(intent, context: context) }
            return
        }
        guard plan.kind == .transfer, fingerprint == plan.sourceFingerprint,
              pending == nil || pending?.token == plan.sourceJournalToken || pending?.token == intent.transferToken else {
            throw MovieNightCompletionWorkflowError.sourceChanged
        }
        if let pending, pending.token == intent.transferToken {
            guard pending.isBacklog == false, let payload = pending.movie,
                  try MovieNightCompletionMoviePlan.fingerprint(payload) == plan.watchedFingerprint else {
                throw MovieNightCompletionWorkflowError.sourceChanged
            }
        }
        try checkCompletionDuplicate(source.movie, isBacklog: true)
        // Commit the current baseline first, so journal replay cannot lose ratings
        // which were newer than a previously deferred list snapshot.
        try checkpointCompletionMovieCaches()
        var watched = source.movie
        watched.watchedDate = intent.completion.watchedDate
        if let location = intent.completion.location { watched.watchedLocation = location }
        try movieDirtyJournal.recordSaveConfirmed(movie: watched, isBacklog: false,
            groupId: context.groupId, token: intent.transferToken)
        let oldBacklog = backlogMovies
        let previous = isApplyingCloudUpdate
        isApplyingCloudUpdate = true
        movies.append(watched)
        backlogMovies.removeAll { $0.id == id }
        isApplyingCloudUpdate = previous
        moviePresenceMergeState.record(oldList: oldBacklog, newList: backlogMovies,
            watched: movies, backlog: backlogMovies, groupId: context.groupId)
        // A failed cache write leaves the durable save and current arrays intact.
        // It is a recoverable partial step, never a reported local success.
        try checkpointCompletionMovieCaches()
        try finishCompletionMovieQueue(intent, context: context)
    }

    private func checkpointCompletionMovieCaches() throws {
        try persistCloudBaseline(watched: movies, backlog: backlogMovies, groupId: currentGroupId)
        guard try persistence.loadMoviesStrict(groupId: currentGroupId) == movies,
              try persistence.loadBacklogMoviesStrict(groupId: currentGroupId) == backlogMovies else {
            throw MovieNightCompletionWorkflowError.verification
        }
    }

    private func finishCompletionMovieQueue(_ intent: MovieNightCompletionIntent,
                                            context: MovieRatingWriteContext) throws {
        if cloudSyncCoordinator != nil {
            // Reuse the recorded token, without generating a second save intention.
            restorePendingMovieCloudWritesForCurrentGroup()
        } else if let id = intent.moviePlan.movieID {
            // In local-only mode the verified caches now own this fact. A stale
            // recovery payload must not overwrite a later local metadata edit.
            try movieDirtyJournal.removeStrict(movieID: id, matchingToken: intent.transferToken, groupId: context.groupId)
        }
    }
}
