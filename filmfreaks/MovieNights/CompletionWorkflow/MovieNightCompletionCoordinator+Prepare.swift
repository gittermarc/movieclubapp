import Foundation

extension MovieNightCompletionCoordinator {
    /// nil movieID is an explicit request to finish without a movie. A suggested
    /// display reference is never a source or a fallback for a deleted movie.
    func prepare(eventID: UUID, operationID: UUID = UUID(), movieID: UUID?, watchedDate: Date,
                 location: String? = nil) throws -> MovieNightCompletionWorkflowRequest {
        let context = movies.ratingWriteContext
        guard nights.isLoaded, let group = context.groupId,
              users.currentGroupId == group, nights.activeContext == context,
              let actor = users.selectedUser?.id, users.users.contains(where: { $0.id == actor }),
              let access = authorization(context), now().timeIntervalSince1970.isFinite,
              watchedDate.timeIntervalSince1970.isFinite,
              let event = nights.events(for: group).first(where: { $0.id == eventID }) else {
            throw MovieNightCompletionWorkflowError.unavailable
        }
        let key = MovieNightCompletion.storageKey(eventID: eventID, groupID: group)
        let existing = try journal.entries()[key]
        let session = MovieNightCompletionSession(movieStore: movies, userStore: users, movieNightStore: nights)
        let intent: MovieNightCompletionIntent
        let eventRequest: MovieNightCompletionRequest
        if let existing {
            guard existing.completion.actorUserID == actor, existing.moviePlan.movieID == movieID,
                  existing.completion.watchedDate == Date(timeIntervalSince1970: watchedDate.timeIntervalSince1970),
                  existing.completion.location == location else {
                throw MovieNightCompletionWorkflowError.eventChanged
            }
            intent = existing
            if intent.stage != .finished, let id = movieID {
                _ = try movies.completionMovieSource(id: id, context: context)
            }
            eventRequest = try session.prepare(eventID: eventID, completionID: intent.id,
                completedAt: intent.completion.completedAt, watchedDate: intent.completion.watchedDate,
                actualMovie: intent.completion.actualMovie, location: intent.completion.location)
        } else {
            guard event.completionPayload == nil else { throw MovieNightCompletionWorkflowError.eventChanged }
            guard event.status != .cancelled else { throw MovieNightCompletionWorkflowError.cancelled }
            guard event.proposedStart <= now() else { throw MovieNightCompletionWorkflowError.notStarted }
            let ref = try movieID.map { MovieNightMovieRef(movie: try movies.completionMovieSource(id: $0, context: context).movie) }
            eventRequest = try session.prepare(eventID: eventID, completionID: operationID, completedAt: now(),
                watchedDate: watchedDate, actualMovie: ref, location: location)
            let plan = try movies.completionMoviePlan(id: movieID, context: context,
                watchedDate: eventRequest.completion.watchedDate, location: location)
            intent = MovieNightCompletionIntent(completion: eventRequest.completion,
                originalActivationID: context.activationID, originalProfileActivationID: eventRequest.profileActivationID,
                expectedEvent: eventRequest.expectedEvent, moviePlan: plan, transferToken: UUID())
        }
        try intent.validate()
        try MovieNightCompletionEventRevision.validate(event, intent: intent, now: now())
        return .init(intent: intent, session: session, eventRequest: eventRequest,
            authorization: access, movieRevision: movies.completionMovieRevision(id: movieID), movieStore: movies)
    }

    func validate(_ request: MovieNightCompletionWorkflowRequest, intent: MovieNightCompletionIntent) throws {
        guard isCurrent(request), !Task.isCancelled else { throw MovieNightCompletionWorkflowError.unavailable }
        guard request.eventRequest.permit.isValid else { throw MovieNightCompletionWorkflowError.eventChanged }
        let event = nights.events(for: intent.completion.groupID).first { $0.id == intent.completion.eventID }
        try MovieNightCompletionEventRevision.validate(event, intent: intent, now: now())
        if intent.stage != .finished {
            guard movies.completionMovieRevision(id: intent.moviePlan.movieID) == request.movieRevision else {
                throw MovieNightCompletionWorkflowError.sourceChanged
            }
        }
    }
}
