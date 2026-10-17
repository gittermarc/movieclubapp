import Foundation

nonisolated enum RatingMutationBlock: String, Codable, Sendable {
    case waitingForGroupContext
    case permanentFailure
    case retryLimit
    case conflict
    case journalFailure
}

/// Retry and conflict state is persisted together with the complete local intention.
nonisolated struct RatingJournalEntry: Codable, Equatable, Sendable {
    var mutation: RatingCloudMutation
    var attempts: Int
    var nextAttemptAt: Date?
    var block: RatingMutationBlock?
    var lastError: String?
    var serverRating: Rating?

    init(
        mutation: RatingCloudMutation,
        attempts: Int = 0,
        nextAttemptAt: Date? = nil,
        block: RatingMutationBlock? = nil,
        lastError: String? = nil,
        serverRating: Rating? = nil
    ) {
        self.mutation = mutation
        self.attempts = attempts
        self.nextAttemptAt = nextAttemptAt
        self.block = block
        self.lastError = lastError
        self.serverRating = serverRating
    }
}

@MainActor
protocol RatingMutationJournaling {
    /// Finds contexts present on disk, including contexts no longer in the UI's group list.
    func storedGroupIDs() throws -> [String?]
    func entries(groupId: String?) throws -> [RatingJournalEntry]
    func upsert(_ entry: RatingJournalEntry) throws
    @discardableResult
    func remove(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool
}

extension RatingMutationJournaling {
    /// Existing in-memory/test journals need not provide directory discovery.
    func storedGroupIDs() throws -> [String?] { [] }
}
