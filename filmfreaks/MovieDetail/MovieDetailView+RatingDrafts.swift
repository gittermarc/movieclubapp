import Foundation
internal import SwiftUI

extension MovieDetailView {
    /// Group and selection change in separate stores. Never associate an old
    /// group's selected member with the newly activated group in that interval.
    var ratingDraftContext: RatingDraftEditorContext? {
        RatingDraftContextResolver.context(
            groupId: movieStore.currentGroupId,
            userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser,
            members: userStore.users,
            movieId: movie.id,
            writeContext: movieStore.ratingWriteContext
        )
    }

    var ratingMovieIsAvailable: Bool {
        movieStore.movies.contains(where: { $0.id == movie.id })
            || movieStore.backlogMovies.contains(where: { $0.id == movie.id })
    }

    var ratingMovieIsBacklog: Bool {
        !movieStore.movies.contains(where: { $0.id == movie.id })
            && movieStore.backlogMovies.contains(where: { $0.id == movie.id })
    }

    var submittedRatingForDraft: Rating? {
        guard let context = ratingDraftContext else { return nil }
        let current = movieStore.movies.first(where: { $0.id == context.key.movieId })
            ?? movieStore.backlogMovies.first(where: { $0.id == context.key.movieId })
        let baselineID = ratingDraftEditor.context == context ? ratingDraftEditor.baselineRatingID : nil
        return RatingDraftContextResolver.rating(
            in: current?.ratings ?? [], reviewerId: context.key.reviewerId,
            reviewerName: context.reviewerName, baselineRatingID: baselineID
        )
    }

    func activateRatingDraft() async {
        guard !Task.isCancelled else { return }
        let context = ratingDraftContext
        toastDismissWorkItem?.cancel()
        showSaveToast = false
        await ratingDraftEditor.activate(
            context: context, submittedRating: submittedRatingForDraft,
            isAvailable: ratingMovieIsAvailable, isBacklog: ratingMovieIsBacklog
        )
        // Loading the draft may reveal the stable Rating.id of a legacy
        // contribution whose display name changed while this editor was closed.
        guard !Task.isCancelled, ratingDraftContext == context,
              ratingDraftEditor.context == context else { return }
        refreshRatingDraftAvailability()
    }

    func refreshRatingDraftAvailability() {
        guard ratingDraftEditor.context == ratingDraftContext else { return }
        ratingDraftEditor.refreshSubmittedRating(
            submittedRatingForDraft, isAvailable: ratingMovieIsAvailable, isBacklog: ratingMovieIsBacklog
        )
    }

    func checkpointRatingDraft() {
        RatingDraftLifecycleCheckpoint.schedule(ratingDraftEditor)
    }
}
