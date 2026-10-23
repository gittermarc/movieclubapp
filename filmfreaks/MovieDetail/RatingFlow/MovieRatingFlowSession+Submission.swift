import Foundation

extension MovieRatingFlowSession {
    /// The caller's task retains the session until PR-3 admission and revision cleanup
    /// finish, even if filtering removed the original row or the host was dismissed.
    @discardableResult
    func save(movieStore: MovieStore, userStore: UserStore) async -> MovieRatingSaveResult? {
        await submit(movieStore: movieStore, userStore: userStore).result
    }

    func saveForContinuation(movieStore: MovieStore, userStore: UserStore) async -> MovieRatingFlowSaveAttempt {
        bindSubmissionIdentity(userStore: userStore)
        let profileRevision = self.profileRevision
        let memberGroupActivationID = userStore.groupActivationID
        let attempt = await submit(movieStore: movieStore, userStore: userStore)
        if attempt.result?.isLocallyAccepted == true, attempt.receipt == nil,
           self.profileRevision == profileRevision, userStore.groupActivationID == memberGroupActivationID,
           !hasDeparted, isCurrent(movieStore: movieStore, userStore: userStore),
           editor.context == context(movieStore: movieStore, userStore: userStore) {
            setFeedback(editor.errorMessage
                ?? (editor.hasPendingChanges
                    ? "Deine neuere Eingabe bleibt erhalten. Bitte speichere sie vor dem Weitergehen noch einmal."
                    : "Der Bewertungsstand hat sich während des Speicherns geändert. Bitte prüfe ihn vor dem Weitergehen."))
        }
        return attempt
    }

    func canLeave(after receipt: MovieRatingFlowSaveReceipt,
                  movieStore: MovieStore, userStore: UserStore) -> Bool {
        !hasDeparted && !isSelectingMember && receipt.sessionID == request.id
            && receipt.operationID == saveOperationID && receipt.result.isLocallyAccepted
            && receipt.profileRevision == profileRevision
            && receipt.memberGroupActivationID == userStore.groupActivationID
            && receipt.submission.key.movieId == request.movieId
            && receipt.submission.context.writeContext == request.writeContext
            && movieStore.ratingEligibility(for: request.movieId).canSubmitRating
            && isCurrent(movieStore: movieStore, userStore: userStore)
            && editor.context == context(movieStore: movieStore, userStore: userStore)
            && RatingDraftBaseline.matches(submittedRating(movieStore: movieStore, userStore: userStore),
                                           receipt.submission.submittedRating)
            && editor.hasCompleted(receipt.submission, inputRevision: receipt.inputRevision)
    }

    private func submit(movieStore: MovieStore, userStore: UserStore) async -> MovieRatingFlowSaveAttempt {
        bindSubmissionIdentity(userStore: userStore)
        guard !isSelectingMember, isCurrent(movieStore: movieStore, userStore: userStore),
              editor.context == context(movieStore: movieStore, userStore: userStore) else { return .init() }
        let eligibility = movieStore.ratingEligibility(for: request.movieId)
        guard eligibility.canSubmitRating else {
            setFeedback(eligibility.feedbackText)
            refresh(movieStore: movieStore, userStore: userStore)
            return .init(.notAllowed(message: eligibility.feedbackText))
        }
        refresh(movieStore: movieStore, userStore: userStore)
        let content = editor.content
        if submittedRating(movieStore: movieStore, userStore: userStore) == nil,
           !content.scores.values.contains(where: { $0 > 0 }), content.fazitScore == nil,
           content.comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            setFeedback("Keine Änderungen zum Speichern festgestellt")
            return .init()
        }
        guard let submission = editor.beginSubmission() else { return .init() }
        let operationID = UUID()
        saveOperationID = operationID
        let inputRevision = editor.inputRevision
        let profileRevision = self.profileRevision
        let memberGroupActivationID = userStore.groupActivationID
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
        if self.profileRevision == profileRevision, userStore.groupActivationID == memberGroupActivationID,
           !hasDeparted, isCurrent(movieStore: movieStore, userStore: userStore) {
            refresh(movieStore: movieStore, userStore: userStore)
        }
        let receipt = MovieRatingFlowSaveReceipt(sessionID: request.id, operationID: operationID,
            submission: submission, inputRevision: inputRevision, profileRevision: profileRevision,
            memberGroupActivationID: memberGroupActivationID, result: result)
        let completed = canLeave(after: receipt, movieStore: movieStore, userStore: userStore) ? receipt : nil
        guard showFeedback, self.profileRevision == profileRevision,
              userStore.groupActivationID == memberGroupActivationID,
              !hasDeparted, isCurrent(movieStore: movieStore, userStore: userStore),
              editor.context == context(movieStore: movieStore, userStore: userStore) else {
            return .init(result, receipt: completed)
        }
        setFeedback(editor.errorMessage ?? result.feedbackText)
        return .init(result, receipt: completed)
    }
}
