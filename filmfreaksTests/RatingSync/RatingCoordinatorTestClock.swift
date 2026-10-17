import Foundation
@testable import filmfreaks

/// A cancellation-aware clock; positive sleeps suspend until the test advances time.
@MainActor
final class RatingCoordinatorTestClock: RatingSyncTiming {
    private struct Sleeper {
        let deadline: Date
        let continuation: CheckedContinuation<Void, any Error>
    }

    var now = Date(timeIntervalSince1970: 1_800_000_000)
    private var sleepers: [UUID: Sleeper] = [:]
    private(set) var sleepCount = 0
    var pendingSleepCount: Int { sleepers.count }

    func sleep(for seconds: TimeInterval) async throws {
        try Task.checkCancellation()
        guard seconds > 0 else { return }
        sleepCount += 1
        let id = UUID()
        let deadline = now.addingTimeInterval(seconds)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else {
                    sleepers[id] = Sleeper(deadline: deadline, continuation: continuation)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.cancel(id)
            }
        }
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
        let due = sleepers.filter { $0.value.deadline <= now }
        for (id, sleeper) in due {
            sleepers.removeValue(forKey: id)
            sleeper.continuation.resume()
        }
    }

    private func cancel(_ id: UUID) {
        sleepers.removeValue(forKey: id)?.continuation.resume(throwing: CancellationError())
    }
}
