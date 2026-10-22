import Foundation

extension MovieNightCompletionCoordinator {
    /// Called by the existing app owner after matching initial store loads / a
    /// completed central refresh. It performs no discovery, refresh or polling.
    func resumePending(context: MovieRatingWriteContext) async {
        guard movies.ratingWriteContext == context, let actor = users.selectedUser?.id,
              let access = authorization(context) else { return }
        // Observe selection/member round trips even while waiting for local loads.
        // These audit-free rights belong to this fresh recovery pass only.
        let selection = MovieNightCompletionSession(movieStore: movies, userStore: users, movieNightStore: nights)
        let isCurrent: @MainActor () -> Bool = {
            !Task.isCancelled && selection.contextRemainsCurrent && self.movies.ratingWriteContext == context
                && self.users.currentGroupId == context.groupId && self.users.selectedUser?.id == actor
                && self.users.users.contains(where: { $0.id == actor }) && self.authorization(context) == access
        }
        await nights.initialLoadTask?.value
        guard isCurrent(), let group = context.groupId else { return }
        do {
            let entries = try journal.entries().values.filter { $0.completion.groupID == group && $0.stage != .finished }
                .sorted { $0.id.uuidString < $1.id.uuidString }
            clearJournalIssue()
            for intent in entries {
                guard isCurrent() else { return }
                guard intent.completion.actorUserID == actor else { continue }
                if let issue = intent.pauseReason {
                    publish(outcome(.conflict, intent, message: issue), for: intent)
                    continue
                }
                do {
                    let request = try prepare(eventID: intent.completion.eventID, operationID: intent.id,
                        movieID: intent.moviePlan.movieID, watchedDate: intent.completion.watchedDate,
                        location: intent.completion.location)
                    _ = await complete(request)
                } catch {
                    guard isCurrent() else { return }
                    _ = pause(intent, message: error.localizedDescription)
                    publish(outcome(.conflict, intent, message: error.localizedDescription), for: intent)
                }
            }
        } catch {
            guard isCurrent() else { return }
            reportJournalIssue(error)
        }
    }

    func failure(_ error: Error, request: MovieNightCompletionWorkflowRequest,
                 accepted: MovieNightCompletionIntent?, boundary: MovieNightCompletionOutcome.Boundary) -> MovieNightCompletionOutcome {
        if let checkpoint = error as? MovieNightCompletionWorkflowError, checkpoint == .checkpointInterrupted {
            return outcome(.recoverableFailure, accepted ?? request.intent, boundary: .checkpoint, message: checkpoint.localizedDescription)
        }
        if let access = error as? GroupDiscoveryFailure, access.kind == .permissionDenied || access.kind == .account {
            return outcome(.invalidAction, accepted ?? request.intent, boundary: boundary, message: access.localizedDescription)
        }
        let conflict: Bool
        switch error {
        case MovieNightCompletionWorkflowError.sourceMissing, MovieNightCompletionWorkflowError.sourceChanged,
             MovieNightCompletionWorkflowError.duplicateIdentity, MovieNightCompletionWorkflowError.eventChanged,
             MovieNightCompletionWorkflowError.notStarted, MovieNightCompletionWorkflowError.cancelled,
             MovieNightCompletionError.conflict, MovieNightCompletionError.eventMissing,
             MovieNightCompletionError.invalidPayload, MovieNightCompletionError.superseded:
            conflict = true
        default: conflict = false
        }
        if conflict {
            if let accepted { _ = pause(accepted, message: error.localizedDescription) }
            return outcome(.conflict, accepted ?? request.intent, boundary: boundary, message: error.localizedDescription)
        }
        return outcome(.recoverableFailure, accepted ?? request.intent, boundary: boundary,
            message: "Der Ablauf ist noch nicht vollständig lokal bestätigt: \(error.localizedDescription)")
    }

    @discardableResult
    private func pause(_ intent: MovieNightCompletionIntent, message: String) -> Bool {
        do {
            guard let current = try journal.entries()[intent.key], current.id == intent.id else { return false }
            var next = current
            next.pauseReason = message
            try journal.put(next, replacing: current)
            return true
        } catch {
            reportJournalIssue(error)
            return false
        }
    }
}
