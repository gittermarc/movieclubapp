import Foundation

extension RatingCloudSyncCoordinator {
    /// Overlapping callers share the active drain. No duplicate upload is started for a key.
    func flushNow() async {
        guard !isPaused, !isFlushing, networkIsAvailable(), !Task.isCancelled else { return }
        cancelScheduledFlush()
        isFlushing = true
        onActivity?(true)
        defer {
            isFlushing = false
            onActivity?(false)
            let waiters = drainWaiters
            drainWaiters.removeAll()
            for waiter in waiters { waiter.resume() }
            if !Task.isCancelled { requestFlush() }
        }

        var processed = Set<UUID>()
        while !isPaused, !Task.isCancelled, networkIsAvailable() {
            let ready = queue.ready(at: timing.now, excluding: inFlight).filter {
                !processed.contains($0.mutation.id) && groupIsWritable($0.mutation.key.groupId)
            }
            let wave = Array(ready.prefix(maximumConcurrentSends))
            guard !wave.isEmpty else { break }
            for entry in wave { processed.insert(entry.mutation.id) }
            await withTaskGroup(of: Void.self) { group in
                for entry in wave {
                    group.addTask { @MainActor [self] in
                        await deliver(entry)
                    }
                }
            }
        }
    }

    func deliver(_ snapshot: RatingJournalEntry) async {
        let mutation = snapshot.mutation
        guard !isPaused, groupIsWritable(mutation.key.groupId), queue.contains(mutation), !inFlight.contains(mutation.key), !Task.isCancelled else { return }
        var entry = snapshot
        if entry.attempts >= retryPolicy.maximumAttempts {
            entry.block = .retryLimit
            _ = persistState(entry)
            return
        }
        entry.attempts += 1
        entry.nextAttemptAt = nil
        guard persistState(entry) else { return }
        inFlight.insert(mutation.key)
        defer { inFlight.remove(mutation.key) }

        do {
            beforeSend?(mutation)
            let outcome = try await transport.send(mutation)
            let isCurrent = queue.contains(mutation)
            guard isCurrent else {
                onEvent(.completed(mutation: mutation, outcome: outcome, isCurrent: false))
                return
            }
            switch outcome {
            case .applied, .deleted:
                do {
                    // The journal remains the durable authority until the final cache
                    // checkpoint succeeds. A disk error must never look like a cloud ACK.
                    try beforeAcknowledgement?(mutation, outcome)
                    guard try journal.remove(key: mutation.key, matchingMutationID: mutation.id) else {
                        entry.block = .journalFailure
                        entry.lastError = "Journal acknowledgement did not match the current mutation."
                        queue.put(entry)
                        onEvent(.persistenceFailed(mutation: mutation, message: entry.lastError ?? "Journal acknowledgement failed"))
                        return
                    }
                    queue.remove(mutation)
                    onEvent(.completed(mutation: mutation, outcome: outcome, isCurrent: true))
                    publishPending(groupId: mutation.key.groupId)
                } catch {
                    markPersistenceFailure(entry, error: error)
                }
            case .conflict(let serverRating):
                entry.block = .conflict
                entry.serverRating = serverRating
                entry.lastError = "The server has a newer or ambiguous rating. Explicit resolution required."
                guard persistState(entry) else { return }
                onEvent(.completed(mutation: mutation, outcome: outcome, isCurrent: true))
            }
        } catch {
            guard queue.contains(mutation) else {
                onEvent(.failed(mutation: mutation, block: nil, message: error.localizedDescription, isCurrent: false))
                return
            }
            entry.lastError = error.localizedDescription
            switch retryPolicy.decision(for: error, attempts: entry.attempts) {
            case .retry(let delay):
                entry.nextAttemptAt = timing.now.addingTimeInterval(delay)
            case .blocked(let reason):
                entry.block = reason
            }
            guard persistState(entry) else { return }
            onEvent(.failed(mutation: mutation, block: entry.block, message: error.localizedDescription, isCurrent: true))
        }
    }

    @discardableResult
    func persistState(_ entry: RatingJournalEntry) -> Bool {
        guard queue.contains(entry.mutation) else { return false }
        do {
            try journal.upsert(entry)
            queue.put(entry)
            return true
        } catch {
            markPersistenceFailure(entry, error: error)
            return false
        }
    }

    func markPersistenceFailure(_ entry: RatingJournalEntry, error: Error) {
        guard queue.contains(entry.mutation) else { return }
        var blocked = entry
        blocked.block = .journalFailure
        blocked.lastError = error.localizedDescription
        queue.put(blocked)
        onEvent(.persistenceFailed(mutation: entry.mutation, message: error.localizedDescription))
    }
}
