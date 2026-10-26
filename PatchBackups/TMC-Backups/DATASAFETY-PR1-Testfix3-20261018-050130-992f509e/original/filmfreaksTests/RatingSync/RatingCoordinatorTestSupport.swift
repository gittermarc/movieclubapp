import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class RatingCoordinatorTestJournal: RatingMutationJournaling {
    enum Failure: Error { case write, acknowledgement }
    let base: RatingCloudDirtyJournal
    var failWrites = false
    var failAcknowledgements = false
    private(set) var writes: [RatingJournalEntry] = []

    init(rootURL: URL) { base = RatingCloudDirtyJournal(rootURL: rootURL) }

    func storedGroupIDs() throws -> [String?] { try base.storedGroupIDs() }

    func entries(groupId: String?) throws -> [RatingJournalEntry] {
        try base.entries(groupId: groupId)
    }

    func upsert(_ entry: RatingJournalEntry) throws {
        if failWrites { throw Failure.write }
        try base.upsert(entry)
        writes.append(entry)
    }

    func remove(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        if failAcknowledgements { throw Failure.acknowledgement }
        return try base.remove(key: key, matchingMutationID: matchingMutationID)
    }
}

@MainActor
final class RatingCoordinatorTestTransport: RatingCloudTransport {
    var handler: (@MainActor (RatingCloudMutation) async throws -> RatingCloudOutcome)?
    var hold = false
    private(set) var sent: [RatingCloudMutation] = []
    private(set) var active = 0
    private(set) var maximumActive = 0
    private var pending: [UUID: CheckedContinuation<RatingCloudOutcome, any Error>] = [:]

    func send(_ mutation: RatingCloudMutation) async throws -> RatingCloudOutcome {
        sent.append(mutation)
        active += 1
        maximumActive = max(active, maximumActive)
        defer { active -= 1 }
        if let handler { return try await handler(mutation) }
        if hold {
            return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<RatingCloudOutcome, any Error>) in
                pending[mutation.id] = continuation
            }
        }
        return mutation.operation == .delete ? .deleted : .applied(serverRating: mutation.rating)
    }

    func finish(_ mutation: RatingCloudMutation, with result: Result<RatingCloudOutcome, any Error>) {
        pending.removeValue(forKey: mutation.id)?.resume(with: result)
    }

    func releaseAll() {
        let remaining = pending
        pending.removeAll()
        for continuation in remaining.values { continuation.resume(throwing: CancellationError()) }
    }
}

@MainActor
final class RatingCoordinatorTestState {
    var online = true
    var events: [RatingSyncEvent] = []
}

@MainActor
final class RatingCoordinatorTestFixture {
    let rootURL: URL
    let journal: RatingCoordinatorTestJournal
    let cloud: RatingCoordinatorTestTransport
    let clock: RatingCoordinatorTestClock
    let state: RatingCoordinatorTestState
    let coordinator: RatingCloudSyncCoordinator

    init(maximumConcurrentSends: Int = 3, maximumAttempts: Int = 5, debounce: TimeInterval = 10) throws {
        let rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        let journal = RatingCoordinatorTestJournal(rootURL: rootURL)
        let cloud = RatingCoordinatorTestTransport()
        let clock = RatingCoordinatorTestClock()
        let state = RatingCoordinatorTestState()
        self.rootURL = rootURL
        self.journal = journal
        self.cloud = cloud
        self.clock = clock
        self.state = state
        coordinator = RatingCloudSyncCoordinator(
            journal: journal, transport: cloud, timing: clock,
            retryPolicy: RatingRetryPolicy(maximumAttempts: maximumAttempts, baseDelay: 2),
            maximumConcurrentSends: maximumConcurrentSends, debounce: debounce,
            networkIsAvailable: { state.online }, onEvent: { state.events.append($0) }
        )
    }

    func enqueue(movieId: UUID = UUID(), reviewerId: UUID = UUID(), groupId: String? = "group-a", comment: String = "Test") throws -> RatingCloudMutation {
        try coordinator.queueUpsert(
            rating: Rating(reviewerId: reviewerId, reviewerName: "Marc", scores: [.action: 3], comment: comment),
            movieId: movieId, groupId: groupId
        )
    }

    func cleanup() {
        coordinator.cancelScheduledFlush()
        cloud.handler = nil
        cloud.releaseAll()
        try? FileManager.default.removeItem(at: rootURL)
    }
}

@MainActor
func ratingCoordinatorEventually(_ condition: @MainActor () -> Bool) async throws {
    for _ in 0..<200 {
        if condition() { return }
        await Task.yield()
    }
    Issue.record("The deterministic coordinator task did not reach the expected state.")
    throw RatingCoordinatorTestJournal.Failure.write
}
