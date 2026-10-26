import Foundation

nonisolated enum MovieNightFilmSelectionProof {
    /// Merge immutable application history without rolling back any current
    /// movie, note, term, lifecycle or scheduling value.
    static func preserving(_ stored: MovieNightEvent, in incoming: MovieNightEvent) throws -> MovieNightEvent {
        guard stored.id == incoming.id, stored.groupId == incoming.groupId,
              incoming.completionPayload == nil,
              let prior = try stored.planningState(),
              let proofs = prior.filmSelectionOperations, !proofs.isEmpty,
              incoming.planningIssue == nil else { return incoming }
        let state = try incoming.planningState()
        var combined = state?.filmSelectionOperations ?? []
        for proof in proofs where !combined.contains(proof) { combined.append(proof) }
        guard combined != state?.filmSelectionOperations else { return incoming }
        var next = incoming
        next.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
            term: state?.term ?? incoming.termIdentity(), operationID: state?.operationID ?? prior.operationID,
            movieRevisionID: state?.effectiveMovieRevisionID,
            filmSelectionOperations: combined))
        return next
    }
}
