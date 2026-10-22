import Foundation

extension MovieNightCompletionCoordinator {
    func run(_ request: MovieNightCompletionWorkflowRequest) async -> MovieNightCompletionOutcome {
        var boundary = MovieNightCompletionOutcome.Boundary.checkpoint
        var accepted: MovieNightCompletionIntent?
        do {
            try validate(request, intent: request.intent)
            let secured = await handoffs.secureForMovieNightCompletion()
            try validate(request, intent: request.intent)
            guard secured else {
                return outcome(.recoverableFailure, request.intent, boundary: .checkpoint,
                    message: "Der Bewertungsentwurf konnte nicht gesichert oder das Fenster nicht freigegeben werden. Bitte erneut versuchen.")
            }
            if request.intent.stage != .finished {
                try await verifyWriteAccess(request.eventRequest.context)
                try validate(request, intent: request.intent)
            }
            let snapshot = try await nights.confirmCompletionBase(request.eventRequest,
                isCurrent: { [weak self] in self?.isCurrent(request) == true })
            try validate(request, intent: request.intent)
            boundary = .intent
            accepted = try await handoffs.performMovieNightCompletionStep {
                try self.validate(request, intent: request.intent)
                if let saved = try self.journal.entries()[request.intent.key] {
                    guard saved.id == request.intent.id, self.sameSelection(saved, request.intent) else {
                        throw MovieNightCompletionWorkflowError.eventChanged
                    }
                    return saved
                }
                return try self.journal.put(request.intent, replacing: nil)
            }
            try validate(request, intent: request.intent)
            guard var intent = accepted else { throw MovieNightCompletionWorkflowError.journalInvalid }
            if intent.stage == .finished {
                // Only existing recovery markers may repair an outbox. A finished
                // workflow never creates another identical completion operation.
                nights.restoreCompletionSeeds(snapshot)
                return try finishedOutcome(intent, eventPending: snapshot.pendingCompletionIDs[intent.key] == intent.id)
            }
            try await didReach(.intent)
            try validate(request, intent: intent)
            if intent.stage == .accepted {
                boundary = .movie
                let movieIntent = intent
                try await handoffs.performMovieNightCompletionStep {
                    try self.validate(request, intent: movieIntent)
                    defer { request.movieRevision = self.movies.completionMovieRevision(id: movieIntent.moviePlan.movieID) }
                    let transfer = { try self.movies.commitCompletionMovie(movieIntent, context: request.eventRequest.context) }
                    if let lease = request.movieLease { try lease.performTransfer(transfer) }
                    else { try transfer() }
                }
                try await didReach(.movie)
                try validate(request, intent: intent)
                boundary = .movieProgress
                var next = intent
                next.stage = .movieCommitted
                next.pauseReason = nil
                intent = try journal.put(next, replacing: intent)
                accepted = intent
                try await didReach(.movieProgress)
            }
            try validate(request, intent: intent)
            try movies.verifyCompletionMoviePresent(intent, context: request.eventRequest.context)
            boundary = .checkpoint
            let eventSecured = await handoffs.secureForMovieNightCompletion()
            try validate(request, intent: intent)
            guard eventSecured else {
                return outcome(.recoverableFailure, intent, boundary: .checkpoint,
                    message: "Der Film ist gesichert. Ein offener Bewertungsentwurf muss vor dem Eventabschluss erneut gesichert werden.")
            }
            try movies.verifyCompletionMoviePresent(intent, context: request.eventRequest.context)
            boundary = .event
            let receipt = try await request.session.commit(request.eventRequest)
            try validate(request, intent: intent)
            try movies.verifyCompletionMoviePresent(intent, context: request.eventRequest.context)
            try await didReach(.event)
            try validate(request, intent: intent)
            boundary = .finish
            var next = intent
            next.stage = .finished
            next.pauseReason = nil
            intent = try journal.put(next, replacing: intent)
            accepted = intent
            try await didReach(.finish)
            try validate(request, intent: intent)
            let pending: Bool
            switch receipt.delivery {
            case .localOnly: pending = false
            case .queued, .pendingRetry: pending = true
            }
            return try finishedOutcome(intent, eventPending: pending)
        } catch {
            guard isCurrent(request), !Task.isCancelled else { return invalid(request) }
            return failure(error, request: request, accepted: accepted, boundary: boundary)
        }
    }

    func finishedOutcome(_ intent: MovieNightCompletionIntent, eventPending: Bool) throws -> MovieNightCompletionOutcome {
        let moviePending: Bool
        if movies.cloudSyncCoordinator != nil, let id = intent.moviePlan.movieID {
            moviePending = try movies.movieDirtyJournal.entriesStrict(groupId: intent.completion.groupID).contains { $0.movieId == id }
        } else { moviePending = false }
        let eventQueued = nights.cloudSyncCoordinator?.hasPendingCompletion(eventID: intent.completion.eventID,
            groupID: intent.completion.groupID, completionID: intent.id) == true
        let queued = (eventPending && nights.cloudSyncCoordinator != nil) || eventQueued || moviePending
        return outcome(queued ? .syncPending : .locallyComplete, intent,
            message: queued ? "Filmabend lokal abgeschlossen – Synchronisierung ausstehend." : "Filmabend lokal abgeschlossen.")
    }
}
