import Foundation

/// One coordinator/journal writer owns the application-support root in a process.
@MainActor
final class RatingCloudSyncCoordinator {
    let journal: any RatingMutationJournaling
    let transport: any RatingCloudTransport
    let timing: any RatingSyncTiming
    let retryPolicy: RatingRetryPolicy
    let maximumConcurrentSends: Int
    let debounce: TimeInterval
    let networkIsAvailable: () -> Bool
    let groupIsWritable: (String?) -> Bool
    let onEvent: (RatingSyncEvent) -> Void
    let beforeAcknowledgement: ((RatingCloudMutation, RatingCloudOutcome) throws -> Void)?
    let beforeSend: ((RatingCloudMutation) -> Void)?
    let onActivity: ((Bool) -> Void)?

    var queue = RatingMutationQueue()
    var inFlight = Set<RatingMutationKey>()
    var isFlushing = false
    var scheduledFlush: Task<Void, Never>?
    var scheduledDate: Date?
    private(set) var isPaused = false
    var drainWaiters: [CheckedContinuation<Void, Never>] = []

    init(
        journal: any RatingMutationJournaling,
        transport: any RatingCloudTransport,
        timing: (any RatingSyncTiming)? = nil,
        retryPolicy: RatingRetryPolicy? = nil,
        maximumConcurrentSends: Int = 3,
        debounce: TimeInterval = 0.6,
        networkIsAvailable: @escaping () -> Bool = { true },
        groupIsWritable: @escaping (String?) -> Bool = { _ in true },
        onEvent: @escaping (RatingSyncEvent) -> Void = { _ in },
        beforeAcknowledgement: ((RatingCloudMutation, RatingCloudOutcome) throws -> Void)? = nil,
        beforeSend: ((RatingCloudMutation) -> Void)? = nil,
        onActivity: ((Bool) -> Void)? = nil
    ) {
        self.journal = journal
        self.transport = transport
        if let timing {
            self.timing = timing
        } else {
            self.timing = SystemRatingSyncTiming()
        }
        if let retryPolicy {
            self.retryPolicy = retryPolicy
        } else {
            self.retryPolicy = RatingRetryPolicy()
        }
        self.maximumConcurrentSends = max(1, min(10, maximumConcurrentSends))
        self.debounce = debounce.isFinite ? max(0, debounce) : 0.6
        self.networkIsAvailable = networkIsAvailable
        self.groupIsWritable = groupIsWritable
        self.onEvent = onEvent
        self.beforeAcknowledgement = beforeAcknowledgement
        self.beforeSend = beforeSend
        self.onActivity = onActivity
    }

    @discardableResult
    func queueUpsert(rating: Rating, movieId: UUID, groupId: String?) throws -> RatingCloudMutation {
        let mutation = try RatingMutationFactory.makeUpsert(
            rating: rating, movieId: movieId, groupId: groupId, now: timing.now
        )
        try enqueue(mutation)
        return mutation
    }

    @discardableResult
    func queueDelete(movieId: UUID, groupId: String?, reviewerId: UUID) throws -> RatingCloudMutation {
        let mutation = RatingMutationFactory.makeDelete(
            movieId: movieId, groupId: groupId, reviewerId: reviewerId, now: timing.now
        )
        try enqueue(mutation)
        return mutation
    }

    func enqueue(_ mutation: RatingCloudMutation) throws {
        let entry = RatingJournalEntry(mutation: mutation)
        do { try journal.upsert(entry) }
        catch {
            onEvent(.persistenceFailed(mutation: mutation, message: error.localizedDescription))
            throw error
        }
        queue.put(entry)
        publishPending(groupId: mutation.key.groupId)
        requestFlush()
    }

    /// Call for every relevant group at startup, including nil for the default context.
    func restore(groupId: String?) throws {
        do {
            let entries = try journal.entries(groupId: groupId)
            queue.restore(entries, groupId: groupId)
        } catch {
            onEvent(.persistenceFailed(mutation: nil, message: error.localizedDescription))
            throw error
        }
        publishPending(groupId: groupId)
        requestFlush()
    }

    func pendingEntries(groupId: String?) -> [RatingJournalEntry] {
        queue.entries(groupId: groupId)
    }

    /// Explicitly cancels a rating belonging to a movie already removed locally.
    /// This never sends a CloudKit deletion or removes a newer replacement mutation.
    @discardableResult
    func discard(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        guard let entry = queue.entriesByKey[key], entry.mutation.id == matchingMutationID else { return false }
        guard try journal.remove(key: key, matchingMutationID: matchingMutationID) else { return false }
        queue.remove(entry.mutation)
        publishPending(groupId: key.groupId)
        requestFlush()
        return true
    }

    /// Explicit permission/account/context recovery. Conflicts require a separate resolution.
    @discardableResult
    func retryBlocked(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        guard var entry = queue.entriesByKey[key], entry.mutation.id == matchingMutationID,
              entry.block != nil, entry.block != .conflict else { return false }
        entry.block = nil
        entry.attempts = 0
        entry.nextAttemptAt = nil
        entry.lastError = nil
        try journal.upsert(entry)
        queue.put(entry)
        requestFlush()
        return true
    }

    /// Persists the authoritative cache through the same checkpoint as a successful send.
    @discardableResult
    func acceptServer(key: RatingMutationKey, matchingMutationID: UUID) throws -> Bool {
        guard let entry = queue.entriesByKey[key], entry.mutation.id == matchingMutationID,
              entry.block == .conflict, let serverRating = entry.serverRating else { return false }
        do {
            try beforeAcknowledgement?(entry.mutation, .conflict(serverRating: serverRating))
        } catch {
            markPersistenceFailure(entry, error: error)
            throw error
        }
        guard try journal.remove(key: key, matchingMutationID: matchingMutationID) else { return false }
        queue.remove(entry.mutation)
        publishPending(groupId: key.groupId)
        return true
    }

    func cancelScheduledFlush() {
        scheduledFlush?.cancel()
        scheduledFlush = nil
        scheduledDate = nil
    }

    /// Coalesces triggers without postponing an earlier scheduled flush indefinitely.
    func requestFlush() {
        guard !isPaused, !isFlushing, networkIsAvailable() else { return }
        let next = queue.entriesByKey.values.filter { $0.block == nil && groupIsWritable($0.mutation.key.groupId) }.map {
            max($0.nextAttemptAt ?? timing.now.addingTimeInterval(debounce), timing.now)
        }.min()
        guard let next else { cancelScheduledFlush(); return }
        if let scheduledDate, scheduledDate <= next { return }
        cancelScheduledFlush()
        scheduledDate = next
        scheduledFlush = Task { [weak self, timing] in
            do { try await timing.sleep(for: max(0, next.timeIntervalSince(timing.now))) }
            catch { return }
            guard !Task.isCancelled, let self else { return }
            self.scheduledFlush = nil
            self.scheduledDate = nil
            await self.flushNow()
        }
    }

    func publishPending(groupId: String?) {
        onEvent(.pendingChanged(groupId: groupId, count: queue.entries(groupId: groupId).count))
    }

    /// Stop new sends synchronously, then let an already accepted cloud request
    /// finish its durable acknowledgement before a recovery snapshot is read.
    func pause() {
        isPaused = true
        cancelScheduledFlush()
    }

    func pauseAndDrain() async {
        pause()
        guard isFlushing else { return }
        await withCheckedContinuation { drainWaiters.append($0) }
    }

    func resume() {
        isPaused = false
        requestFlush()
    }
}
