import Foundation

internal extension MovieStore {
    /// Admission does not suspend: the target and reviewer cannot change while
    /// the old movie baseline and then the full rating intention are committed.
    func upsertRating(
        for movieId: UUID, rating: Rating, context: MovieRatingWriteContext? = nil
    ) async -> MovieRatingSaveResult {
        let context = context ?? ratingWriteContext
        guard context == ratingWriteContext else {
            return .notAllowed(message: "Die Gruppe wurde inzwischen gewechselt.")
        }
        let eligibility = ratingEligibility(for: movieId)
        guard eligibility.canSubmitRating else {
            return .notAllowed(message: eligibility.feedbackText)
        }
        do {
            var rating = rating
            rating.updatedAt = ratingTiming.now
            let mutation = try RatingMutationFactory.makeUpsert(
                rating: rating, movieId: movieId, groupId: context.groupId, now: ratingTiming.now
            )
            return try admitRatingMutation(mutation)
        } catch {
            return ratingAdmissionFailure(error, groupId: context.groupId)
        }
    }

    func deleteRating(
        for movieId: UUID, reviewerId: UUID, context: MovieRatingWriteContext? = nil
    ) async -> MovieRatingSaveResult {
        let context = context ?? ratingWriteContext
        guard context == ratingWriteContext else {
            return .notAllowed(message: "Die Gruppe wurde inzwischen gewechselt.")
        }
        let eligibility = ratingEligibility(for: movieId)
        guard eligibility.canSubmitRating else {
            return .notAllowed(message: eligibility.feedbackText)
        }
        do {
            return try admitRatingMutation(RatingMutationFactory.makeDelete(
                movieId: movieId, groupId: context.groupId, reviewerId: reviewerId, now: ratingTiming.now
            ))
        } catch {
            return ratingAdmissionFailure(error, groupId: context.groupId)
        }
    }

    func deleteRating(
        for movieId: UUID, reviewerName: String, context: MovieRatingWriteContext? = nil
    ) async -> MovieRatingSaveResult {
        let context = context ?? ratingWriteContext
        let name = StableID.canonical(reviewerName)
        guard !name.isEmpty else { return .notAllowed(message: "Das Bewertungsprofil fehlt.") }
        // Prefer the stored identity; names are used only to resolve legacy callers once.
        let existing = movies.first(where: { $0.id == movieId })?.ratings.first {
            StableID.canonical($0.reviewerName) == name
        }
        let reviewerId = existing.map { MovieRatingCloudMerge.reviewerID($0, groupId: context.groupId) }
            ?? StableID.deterministicUUID(
                forName: reviewerName, groupId: GroupScopedStorage.syncGroupKey(for: context.groupId)
            )
        return await deleteRating(for: movieId, reviewerId: reviewerId, context: context)
    }

    private func admitRatingMutation(_ mutation: RatingCloudMutation) throws -> MovieRatingSaveResult {
        try requireReadableMovieCache(groupId: mutation.key.groupId)
        let updated = MovieRatingCloudMerge.overlay(
            movies: movies, mutations: [mutation], groupId: mutation.key.groupId
        )
        if let ratingSyncCoordinator {
            // Journal + baseline form a recoverable transaction. Do not persist the
            // new rating before journal admission, otherwise a failed enqueue could
            // leave an unreported, unsynchronizable change on disk.
            try persistence.saveMoviesImmediately(movies, groupId: mutation.key.groupId)
            try ratingSyncCoordinator.enqueue(mutation)
        } else {
            // Local-only mode still promises a durable successful save.
            try persistence.saveMoviesImmediately(updated, groupId: mutation.key.groupId)
        }
        ratingMergeState.record(mutation)
        ratingOperationErrors.removeValue(forKey: groupKey(mutation.key.groupId))
        let previous = isApplyingRatingUpdate
        isApplyingRatingUpdate = true
        movies = updated
        isApplyingRatingUpdate = previous
        refreshRatingStatus(groupId: mutation.key.groupId)
        return ratingSyncCoordinator == nil ? .saved : .savedPendingSync
    }

    private func ratingAdmissionFailure(_ error: Error, groupId: String?) -> MovieRatingSaveResult {
        ratingOperationErrors[groupKey(groupId)] = error.localizedDescription
        refreshRatingStatus(groupId: groupId)
        return .localFailure(message: "Bewertung konnte nicht gespeichert werden: \(error.localizedDescription)")
    }
}
