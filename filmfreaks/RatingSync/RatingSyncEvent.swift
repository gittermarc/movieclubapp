import Foundation

/// PR 3 must check isCurrent before applying a completion to its local movie snapshot.
nonisolated enum RatingSyncEvent: Equatable, Sendable {
    case pendingChanged(groupId: String?, count: Int)
    case completed(mutation: RatingCloudMutation, outcome: RatingCloudOutcome, isCurrent: Bool)
    case failed(mutation: RatingCloudMutation, block: RatingMutationBlock?, message: String, isCurrent: Bool)
    case persistenceFailed(mutation: RatingCloudMutation?, message: String)
}
