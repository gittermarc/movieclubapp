import Foundation

nonisolated struct MovieNightCompletionIntent: Codable, Equatable, Sendable {
    nonisolated enum Stage: String, Codable, Sendable { case accepted, movieCommitted, finished }
    let completion: MovieNightCompletion
    let originalActivationID: UUID
    let originalProfileActivationID: UUID
    let expectedEvent: MovieNightEvent
    let moviePlan: MovieNightCompletionMoviePlan
    /// Stable token for the one existing Movie save intention, never a delete.
    let transferToken: UUID
    var stage: Stage = .accepted
    var pauseReason: String?

    var id: UUID { completion.completionID }
    var key: String { completion.storageKey }

    func validate() throws {
        try completion.validate(eventID: expectedEvent.id, groupID: expectedEvent.groupId)
        guard moviePlan.movieID == completion.actualMovie?.movieId,
              (moviePlan.kind == .none) == (moviePlan.movieID == nil),
              moviePlan.kind == .none || (moviePlan.sourceFingerprint != nil && moviePlan.watchedFingerprint != nil)
        else { throw MovieNightCompletionWorkflowError.journalInvalid }
    }
}

nonisolated struct MovieNightCompletionOutcome: Equatable, Sendable {
    nonisolated enum Status: Equatable, Sendable {
        case locallyComplete, syncPending, recoverableFailure, invalidAction, conflict
    }
    nonisolated enum Boundary: String, Equatable, Sendable {
        case checkpoint, intent, movie, movieProgress, event, finish
    }
    let status: Status
    let operationID: UUID?
    let movieID: UUID?
    let boundary: Boundary?
    let message: String

    var isLocallyComplete: Bool { status == .locallyComplete || status == .syncPending }
}

/// Captured before any task or handoff. A restored intent gets a fresh session;
/// neither of the persisted activation IDs is treated as a permission.
@MainActor
final class MovieNightCompletionWorkflowRequest {
    let intent: MovieNightCompletionIntent
    let session: MovieNightCompletionSession
    let eventRequest: MovieNightCompletionRequest
    let authorization: GroupDiscoveryTicket
    var movieRevision: UInt64?
    let movieLease: MovieNightCompletionMovieLease?

    init(intent: MovieNightCompletionIntent, session: MovieNightCompletionSession,
         eventRequest: MovieNightCompletionRequest, authorization: GroupDiscoveryTicket,
         movieRevision: UInt64?, movieStore: MovieStore) {
        self.intent = intent
        self.session = session
        self.eventRequest = eventRequest
        self.authorization = authorization
        self.movieRevision = movieRevision
        movieLease = intent.stage != .finished ? intent.moviePlan.movieID.map {
            MovieNightCompletionMovieLease(movies: movieStore, movieID: $0, permit: eventRequest.permit)
        } : nil
    }
}
