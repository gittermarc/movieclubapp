import Foundation

nonisolated struct MovieNightCompletionRequest: Sendable {
    let requestID: UUID
    let context: MovieRatingWriteContext
    let profileActivationID: UUID
    let storeRevision: UUID
    let expectedEvent: MovieNightEvent
    let completion: MovieNightCompletion
    let permit: MovieNightCompletionPermit
}

nonisolated struct MovieNightCompletionReceipt: Sendable {
    nonisolated enum Delivery: Equatable, Sendable {
        case localOnly, queued, pendingRetry(String)
    }
    let event: MovieNightEvent
    let delivery: Delivery
}
