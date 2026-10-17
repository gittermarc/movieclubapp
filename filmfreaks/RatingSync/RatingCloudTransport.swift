import Foundation

/// PR 3 consumes explicit results; conflicts are never an acknowledgement.
@MainActor
protocol RatingCloudTransport {
    func send(_ mutation: RatingCloudMutation) async throws -> RatingCloudOutcome
}

nonisolated enum RatingCloudOutcome: Equatable, Sendable {
    case applied(serverRating: Rating?)
    case deleted
    case conflict(serverRating: Rating)
}

nonisolated enum RatingCloudTransportError: Error, Equatable, Sendable {
    case invalidMutation
    case invalidRoute
    case malformedServerPayload
    case missingOperationResult
}

/// Legacy call sites cannot consume a conflict result yet, so they receive an error.
nonisolated struct RatingCloudConflictError: Error, Sendable {
    let serverRating: Rating
}

nonisolated struct RatingCloudBatchItemFailure: Sendable {
    let index: Int
    let movieId: UUID
    let reviewerId: UUID
    let error: any Error
}

/// The convenience batch attempts every independent item and reports partial success.
nonisolated struct RatingCloudBatchError: Error, Sendable {
    let succeededIndices: [Int]
    let failures: [RatingCloudBatchItemFailure]
}
