import Foundation

/// Suspends an injected snapshot builder without occupying a cooperative worker.
/// Cancellation deliberately does not release the build: context tests must still
/// deliver the old result after a newer activation has already been displayed.
@MainActor
final class SnapshotBuildTestGate {
    nonisolated enum Timeout: Error { case wait }

    private(set) var hasStarted = false
    private(set) var hasFinished = false
    private var released = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    var isHolding: Bool { hasStarted && !released }
    var pendingWaitCount: Int { waiters.count }

    func wait() async {
        hasStarted = true
        if !released {
            await withCheckedContinuation { waiters.append($0) }
        }
        hasFinished = true
    }

    func holdFirstBuild() async {
        guard !hasStarted else { return }
        await wait()
    }

    func release() {
        released = true
        let waiting = waiters
        waiters.removeAll()
        for waiter in waiting { waiter.resume() }
    }
}
