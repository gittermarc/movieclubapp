import Foundation

extension AppRefreshCoordinator {
    func request(reason: AppRefreshReason, context: MovieRatingWriteContext, retryPendingRatings: Bool = false) async -> AppRefreshResult {
        guard !Task.isCancelled, let services, services.currentContext() == context else { return superseded(context) }
        if boundContext != context { contextDidChange(context) }
        if reason == .settingsRetry || retryPendingRatings { pendingRatingRetryContext = context }
        let needsRatingRetry = pendingRatingRetryContext == context
        if reason != .automaticRetry {
            cancelRetry()
            retryAttempt = 0
        }
        scheduledTask?.cancel()
        scheduledTask = nil
        let waiterID = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                guard !Task.isCancelled else {
                    continuation.resume(returning: superseded(context))
                    return
                }
                let waiter = AppRefreshWaiter(id: waiterID, continuation: continuation)
                if let pendingBatch, matches(pendingBatch, context: context) {
                    pendingBatch.merge(reason)
                    pendingBatch.retriesPendingRatings = pendingBatch.retriesPendingRatings || needsRatingRetry
                    pendingBatch.waiters.append(waiter)
                } else if let activeBatch, matches(activeBatch, context: context) {
                    if activeBatch.includes(reason), !needsRatingRetry || (activeBatch.retriesPendingRatings && !activeBatch.ratingsFlushed) {
                        activeBatch.waiters.append(waiter)
                    } else {
                        let next = makeBatch(context: context, reason: reason)
                        next.requiresFreshRead = next.requiresFreshRead || activeBatch.requiresFreshRead
                        next.retriesPendingRatings = next.retriesPendingRatings ||
                            (activeBatch.retriesPendingRatings && !activeBatch.ratingsFlushed) || needsRatingRetry
                        next.waiters = activeBatch.waiters
                        activeBatch.waiters.removeAll()
                        next.waiters.append(waiter)
                        pendingBatch = next
                    }
                } else {
                    discardPendingBatch()
                    let next = makeBatch(context: context, reason: reason)
                    next.retriesPendingRatings = next.retriesPendingRatings || needsRatingRetry
                    next.waiters.append(waiter)
                    pendingBatch = next
                }
                startWorkerIfNeeded()
            }
        } onCancel: { [weak self] in
            Task { @MainActor [weak self] in
                self?.cancelWaiter(waiterID, context: context)
            }
        }
    }

    func makeBatch(context: MovieRatingWriteContext, reason: AppRefreshReason) -> AppRefreshBatch {
        AppRefreshBatch(context: context, reason: reason, runtimeID: runtimeID, contextGeneration: contextGeneration)
    }

    func matches(_ batch: AppRefreshBatch, context: MovieRatingWriteContext) -> Bool {
        batch.context == context && batch.runtimeID == runtimeID && batch.contextGeneration == contextGeneration
    }

    func discardPendingBatch() {
        guard let pendingBatch else { return }
        self.pendingBatch = nil
        complete(pendingBatch, with: superseded(pendingBatch.context))
    }

    func complete(_ batch: AppRefreshBatch, with result: AppRefreshResult) {
        let waiters = batch.waiters
        batch.waiters.removeAll()
        for waiter in waiters { waiter.continuation.resume(returning: result) }
    }

    func cancelWaiter(_ id: UUID, context: MovieRatingWriteContext) {
        for batch in [activeBatch, pendingBatch].compactMap({ $0 }) {
            guard let index = batch.waiters.firstIndex(where: { $0.id == id }) else { continue }
            let waiter = batch.waiters.remove(at: index)
            waiter.continuation.resume(returning: superseded(context))
            return
        }
    }

    func startWorkerIfNeeded() {
        guard workerTask == nil else { return }
        setRefreshing(true)
        workerTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.drainRequests()
            self.workerTask = nil
            self.setRefreshing(false)
            self.finishLegacyWaitersIfIdle()
        }
    }

    func drainRequests() async {
        while pendingBatch != nil || pendingLegacyAction != nil {
            if let batch = pendingBatch {
                pendingBatch = nil
                activeBatch = batch
                let result = await execute(batch)
                activeBatch = nil
                // A stronger request owns the transferred waiters and the one
                // successor. Avoid publishing its intermediate predecessor.
                let hasSuccessor = pendingBatch.map { matches($0, context: batch.context) } ?? false
                if !hasSuccessor, isCurrent(batch), result.status != .superseded {
                    publish(result)
                    scheduleRetryIfNeeded(result, batch: batch)
                }
                complete(batch, with: result)
            } else if let action = pendingLegacyAction {
                pendingLegacyAction = nil
                isRunningLegacy = true
                await action()
                isRunningLegacy = false
                finishLegacyWaitersIfIdle()
            }
        }
    }

    /// Compatibility callers use the same serial arbiter as typed requests.
    func triggerRefresh(debounceSeconds: TimeInterval = 0.35, action: @escaping @MainActor @Sendable () async -> Void) {
        scheduledTask?.cancel()
        scheduledTask = Task { @MainActor [weak self] in
            if debounceSeconds > 0 {
                do { try await Task.sleep(nanoseconds: UInt64(debounceSeconds * 1_000_000_000)) }
                catch { return }
            }
            guard let self, !Task.isCancelled else { return }
            self.scheduledTask = nil
            self.pendingLegacyAction = action
            self.startWorkerIfNeeded()
        }
    }

    func refreshNow(action: @escaping @MainActor @Sendable () async -> Void) async {
        scheduledTask?.cancel()
        scheduledTask = nil
        await withCheckedContinuation { continuation in
            pendingLegacyAction = action
            legacyWaiters.append(continuation)
            startWorkerIfNeeded()
        }
    }

    func finishLegacyWaitersIfIdle() {
        guard !isRunningLegacy, pendingLegacyAction == nil else { return }
        let waiters = legacyWaiters
        legacyWaiters.removeAll()
        for continuation in waiters { continuation.resume() }
    }
}
