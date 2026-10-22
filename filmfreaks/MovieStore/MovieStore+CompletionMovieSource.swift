import Foundation

internal extension MovieStore {
    func completionMovieSource(id: UUID, context: MovieRatingWriteContext) throws -> (movie: Movie, isBacklog: Bool) {
        guard ratingWriteContext == context, context.groupId != nil, !isRepairingMovieCache else {
            throw MovieNightCompletionWorkflowError.unavailable
        }
        try requireReadableMovieCache(groupId: context.groupId)
        let watched = movies.filter { $0.id == id }
        let backlog = backlogMovies.filter { $0.id == id }
        guard watched.count + backlog.count == 1, let movie = (watched + backlog).first else {
            if watched.isEmpty && backlog.isEmpty { throw MovieNightCompletionWorkflowError.sourceMissing }
            throw MovieNightCompletionWorkflowError.duplicateIdentity
        }
        guard movie.groupId == nil || movie.groupId == context.groupId else {
            throw MovieNightCompletionWorkflowError.sourceChanged
        }
        return (movie, !backlog.isEmpty)
    }

    func completionMoviePlan(id: UUID?, context: MovieRatingWriteContext, watchedDate: Date,
                             location: String?) throws -> MovieNightCompletionMoviePlan {
        guard let id else { return .withoutMovie }
        let source = try completionMovieSource(id: id, context: context)
        try checkCompletionDuplicate(source.movie, isBacklog: source.isBacklog)
        let journal = try movieDirtyJournal.entriesStrict(groupId: context.groupId).first { $0.movieId == id }
        guard journal?.operation != .delete else { throw MovieNightCompletionWorkflowError.sourceChanged }
        var target = source.movie
        if source.isBacklog {
            target.watchedDate = watchedDate
            // nil means no explicit new location, not an instruction to erase.
            if let location { target.watchedLocation = location }
        }
        return try .init(kind: source.isBacklog ? .transfer : .link, movieID: id,
            sourceFingerprint: MovieNightCompletionMoviePlan.fingerprint(source.movie),
            watchedFingerprint: MovieNightCompletionMoviePlan.fingerprint(target), sourceJournalToken: journal?.token)
    }

    func checkCompletionDuplicate(_ source: Movie, isBacklog: Bool) throws {
        guard isBacklog else { return }
        // Preserve the existing duplicate policy as an ambiguity check, never as
        // permission to merge different UUIDs or silently delete the other movie.
        if (movies + backlogMovies).contains(where: { $0.id != source.id && Self.metadataMovie($0, matches: source) }) {
            throw MovieNightCompletionWorkflowError.duplicateIdentity
        }
    }

    func completionMovieRevision(id: UUID?) -> UInt64? {
        id.map { moviePresenceMergeState.revision(movieID: $0, groupId: currentGroupId) }
    }

    func verifyCompletionMoviePresent(_ intent: MovieNightCompletionIntent,
                                      context: MovieRatingWriteContext) throws {
        guard let id = intent.moviePlan.movieID else { return }
        let source = try completionMovieSource(id: id, context: context)
        guard !source.isBacklog else { throw MovieNightCompletionWorkflowError.sourceChanged }
        let pending = try movieDirtyJournal.entriesStrict(groupId: context.groupId).first { $0.movieId == id }
        guard pending?.operation != .delete else { throw MovieNightCompletionWorkflowError.sourceChanged }
    }
}
