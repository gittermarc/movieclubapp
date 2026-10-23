import Foundation

extension MovieRatingContinuationModel {
    /// Reserves the window before the first await. The ordinary save method is
    /// shared, but only its stronger receipt can authorize this navigation.
    func saveAndContinue(session: MovieRatingFlowSession,
                         openNext: @escaping @MainActor (UUID) -> Void,
                         feedback: @MainActor (MovieRatingSaveResult) -> Void = { _ in }) async {
        guard let movies = movieStore, let users = userStore, let handoff,
              operationID == nil, !handoff.hasPendingRequest,
              handoff.activeSessionID == session.request.id,
              !session.editor.isSaving, !session.hasDeparted,
              session.editor.canSubmit,
              session.isCurrent(movieStore: movies, userStore: users),
              session.editor.context == session.context(movieStore: movies, userStore: users),
              let context = contextProvider?() else { return }
        if run?.currentRequestID != session.request.id || run.map({ !isCurrent($0) }) == true {
            guard start(context: context, first: session.request) != nil else { return }
        }
        guard let selection = run, isCurrent(selection), let operation = beginOperation() else { return }
        let navigationRevision = handoff.navigationRevision
        let attempt = await session.saveForContinuation(movieStore: movies, userStore: users)
        guard operationID == operation, isCurrent(selection),
              handoff.navigationRevision == navigationRevision,
              handoff.activeSessionID == session.request.id, !handoff.hasPendingRequest else {
            if operationID == operation { cancel() }
            return
        }
        if let result = attempt.result, session.feedbackText == result.feedbackText { feedback(result) }
        guard let receipt = attempt.receipt,
              session.canLeave(after: receipt, movieStore: movies, userStore: users) else {
            endOperation(operation)
            return
        }
        let handoffID = UUID()
        ownedHandoffID = handoffID
        handoff.request({ [weak self] in
            guard let self, self.operationID == operation, self.isCurrent(selection),
                  handoff.navigationRevision == handoffID else { return }
            openNext(selection.id)
        }, onCancel: { [weak self] in
            self?.endOperation(operation)
            if self?.ownedHandoffID == handoffID { self?.ownedHandoffID = nil }
        }, id: handoffID, admission: { [weak self, weak session] in
            guard let self, let session, self.operationID == operation, self.isCurrent(selection),
                  handoff.navigationRevision == handoffID else { return false }
            guard session.canLeave(after: receipt, movieStore: movies, userStore: users) else {
                session.setFeedback(session.editor.errorMessage
                    ?? "Deine neuere Eingabe bleibt erhalten. Bitte speichere sie vor dem Weitergehen noch einmal.")
                return false
            }
            return true
        })
    }
}
