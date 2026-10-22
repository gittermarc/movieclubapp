import Foundation

/// A controlled one-shot sleeper, including cancellation during source changes.
@MainActor
final class ClubHomeFocusBoundaryGate {
    private(set) var intervals: [TimeInterval] = []
    private var order: [UUID] = []
    private var waiters: [UUID: CheckedContinuation<Void, any Error>] = [:]

    var pendingCount: Int { waiters.count }

    func wait(_ interval: TimeInterval) async throws {
        let id = UUID()
        intervals.append(interval)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                if Task.isCancelled { continuation.resume(throwing: CancellationError()) }
                else {
                    order.append(id)
                    waiters[id] = continuation
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in self?.cancel(id) }
        }
    }

    func releaseNext() {
        while !order.isEmpty {
            if let continuation = waiters.removeValue(forKey: order.removeFirst()) {
                continuation.resume()
                return
            }
        }
    }

    func cancelAll() {
        let pending = Array(waiters.values)
        waiters.removeAll()
        order.removeAll()
        for waiter in pending { waiter.resume(throwing: CancellationError()) }
    }

    private func cancel(_ id: UUID) {
        waiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
        order.removeAll { $0 == id }
    }
}
