import Foundation

extension MovieRatingFlowSession {
    /// The caller's task retains the session until PR-3 admission and revision cleanup
    /// finish, even if filtering removed the original row or the host was dismissed.
    @discardableResult
    func save(movieStore: MovieStore, userStore: UserStore) async -> MovieRatingSaveResult? {
        guard !isSelectingMember, isCurrent(movieStore: movieStore, userStore: userStore),
              editor.context == context(movieStore: movieStore, userStore: userStore) else { return nil }
        let eligibility = movieStore.ratingEligibility(for: request.movieId)
        guard eligibility.canSubmitRating else {
            setFeedback(eligibility.feedbackText)
            refresh(movieStore: movieStore, userStore: userStore)
            return .notAllowed(message: eligibility.feedbackText)
        }
        refresh(movieStore: movieStore, userStore: userStore)
        let content = editor.content
        if submittedRating(movieStore: movieStore, userStore: userStore) == nil,
           !content.scores.values.contains(where: { $0 > 0 }), content.fazitScore == nil,
           content.comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setFeedback("Keine Änderungen zum Speichern festgestellt")
            return nil
        }
        guard let submission = editor.beginSubmission() else { return nil }
        let result = await movieStore.upsertRating(
            for: submission.key.movieId, rating: submission.submittedRating,
            context: submission.context.writeContext
        )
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
        guard showFeedback, isCurrent(movieStore: movieStore, userStore: userStore),
              editor.context == context(movieStore: movieStore, userStore: userStore) else { return result }
        setFeedback(result.feedbackText)
        return result
    }
}
