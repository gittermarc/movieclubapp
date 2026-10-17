internal import SwiftUI

extension MovieDetailView {
    var ratingEligibility: MovieRatingEligibility {
        movieStore.ratingEligibility(for: movie.id)
    }

    func saveRating() {
        guard ratingDraftEditor.context == ratingDraftContext else { return }
        let eligibility = movieStore.ratingEligibility(for: movie.id)
        guard eligibility.canSubmitRating else {
            hapticWarning()
            presentSaveToast(eligibility.feedbackText)
            return
        }
        ratingDraftEditor.refreshSubmittedRating(
            submittedRatingForDraft, isAvailable: ratingMovieIsAvailable, isBacklog: ratingMovieIsBacklog
        )
        let content = ratingDraftEditor.content
        let hasCriteria = content.scores.values.contains { $0 > 0 }
        if submittedRatingForDraft == nil, !hasCriteria, content.fazitScore == nil,
           content.comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            hapticWarning()
            presentSaveToast("Keine Änderungen zum Speichern festgestellt")
            return
        }
        guard let submission = ratingDraftEditor.beginSubmission() else { return }
        let editor = ratingDraftEditor
        Task {
            let result = await movieStore.upsertRating(
                for: submission.key.movieId,
                rating: submission.submittedRating,
                context: submission.context.writeContext
            )
            // A later profile/group switch only changes visible feedback. The
            // accepted draft generation is still cleaned up under its original key.
            let accepted: Rating?
            if movieStore.ratingWriteContext == submission.context.writeContext {
                accepted = movieStore.movies.first(where: { $0.id == submission.key.movieId })?
                    .ratings.first(where: { $0.reviewerId == submission.key.reviewerId })
            } else {
                accepted = nil
            }
            let showFeedback = await editor.completeSubmission(
                submission, result: result, submittedRating: accepted
            )
            guard showFeedback, editor.context == ratingDraftContext else { return }
            if result.isLocallyAccepted { hapticSuccess() } else { hapticWarning() }
            presentSaveToast(result.feedbackText)
        }
    }
}
