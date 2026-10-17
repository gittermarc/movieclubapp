import Foundation

/// Clock and cancellation-aware suspension are injectable so queue tests need no real wait.
@MainActor
protocol RatingSyncTiming {
    var now: Date { get }
    func sleep(for seconds: TimeInterval) async throws
}

@MainActor
struct SystemRatingSyncTiming: RatingSyncTiming {
    var now: Date { Date() }

    func sleep(for seconds: TimeInterval) async throws {
        try Task.checkCancellation()
        guard seconds.isFinite, seconds > 0 else { return }
        let deadline = now.addingTimeInterval(seconds)
        while true {
            try Task.checkCancellation()
            let remaining = deadline.timeIntervalSince(now)
            guard remaining > 0 else { return }
            // Convert only bounded chunks to Duration, even for an enormous finite retry hint.
            // Rechecking the wall-clock deadline keeps the advertised minimum delay intact.
            try await Task.sleep(for: .seconds(min(remaining, 86_400)))
        }
    }
}
