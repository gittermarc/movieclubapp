import Foundation

/// Observers suspend instead of occupying Swift's cooperative worker threads.
/// Counts are retained, so events emitted before registration cannot be lost.
nonisolated final class TestEventCounter: @unchecked Sendable {
    nonisolated enum Failure: Error, Equatable {
        case timedOut(expected: Int, observed: Int)
    }

    private let lock = NSLock()
    private var count = 0
    private var waiters: [UUID: (target: Int, waiter: TestEventWaiter)] = [:]

    var value: Int { lock.withLock { count } }
    var pendingWaiterCount: Int { lock.withLock { waiters.count } }

    func increment() {
        let ready = lock.withLock { () -> [TestEventWaiter] in
            count += 1
            let readyIDs = waiters.compactMap { $0.value.target <= count ? $0.key : nil }
            return readyIDs.compactMap { waiters.removeValue(forKey: $0)?.waiter }
        }
        for waiter in ready { waiter.finish(.success(Void())) }
    }

    func wait(for target: Int = 1, timeout: TimeInterval = 10) async throws {
        try Task.checkCancellation()
        let id = UUID()
        let waiter = TestEventWaiter()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                waiter.install(continuation)
                let alreadyReached = lock.withLock { () -> Bool in
                    if count >= target { return true }
                    if !waiter.isFinished { waiters[id] = (target, waiter) }
                    return false
                }
                if alreadyReached { waiter.finish(.success(Void())) }
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + max(0, timeout)) { [weak self, weak waiter] in
                    guard let self, let waiter else { return }
                    self.removeWaiter(id)
                    waiter.finish(.failure(Failure.timedOut(expected: target, observed: self.value)))
                }
            }
        } onCancel: {
            waiter.finish(.failure(CancellationError()))
            self.removeWaiter(id)
        }
        try Task.checkCancellation()
    }

    private func removeWaiter(_ id: UUID) {
        _ = lock.withLock { waiters.removeValue(forKey: id) }
    }
}

/// Resolving before continuation installation is intentional: cancellation can
/// race registration, and every path must resume exactly once.
private nonisolated final class TestEventWaiter: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, any Error>?
    private var result: Result<Void, any Error>?

    var isFinished: Bool { lock.withLock { result != nil } }

    func install(_ continuation: CheckedContinuation<Void, any Error>) {
        let finished = lock.withLock { () -> Result<Void, any Error>? in
            if let result { return result }
            self.continuation = continuation
            return nil
        }
        if let finished { continuation.resume(with: finished) }
    }

    func finish(_ result: Result<Void, any Error>) {
        let pending = lock.withLock { () -> CheckedContinuation<Void, any Error>? in
            guard self.result == nil else { return nil }
            self.result = result
            defer { continuation = nil }
            return continuation
        }
        pending?.resume(with: result)
    }
}

/// Only the synchronous file-access implementation uses the semaphore. Its
/// caller already runs on a dedicated DispatchQueue, never a detached Swift task.
nonisolated final class TestFileOperationGate: @unchecked Sendable {
    nonisolated enum Failure: Error { case heldOnMainThread, releaseTimedOut }
    let started = TestEventCounter()
    let completed = TestEventCounter()
    private let lock = NSLock()
    private let semaphore = DispatchSemaphore(value: 0)
    private var released = false

    func hold(timeout: TimeInterval = 20) throws {
        guard !Thread.isMainThread else { throw Failure.heldOnMainThread }
        started.increment()
        if lock.withLock({ released }) { return }
        guard semaphore.wait(timeout: .now() + max(0, timeout)) == .success else {
            throw Failure.releaseTimedOut
        }
    }

    func release() {
        let needsSignal = lock.withLock { () -> Bool in
            guard !released else { return false }
            released = true
            return true
        }
        if needsSignal { semaphore.signal() }
    }

    /// Release and await the owning async operation on every exit, including a
    /// failed assertion/observation, before its fixture directory can be removed.
    @MainActor
    func whileHeld<Value: Sendable, Failure: Error>(
        operation: Task<Value, Failure>,
        _ body: @MainActor () async throws -> Void
    ) async throws -> Value {
        do {
            try await started.wait()
            try await body()
            release()
            return try await operation.value
        } catch {
            release()
            _ = try? await operation.value
            throw error
        }
    }
}
