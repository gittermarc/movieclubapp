import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingSyncTimingTests {
    @Test func nonpositiveOrNonfiniteSleepNeedsNoWait() async throws {
        let timing = SystemRatingSyncTiming()

        try await timing.sleep(for: 0)
        try await timing.sleep(for: -1)
        try await timing.sleep(for: .nan)
        try await timing.sleep(for: .infinity)
    }

    @Test func cancelledSleepThrowsWithoutWaiting() async {
        let task = Task { @MainActor () -> Bool in
            do {
                try await SystemRatingSyncTiming().sleep(for: 1e300)
                return false
            } catch is CancellationError {
                return true
            } catch {
                return false
            }
        }
        task.cancel()

        let wasCancelled = await task.value
        #expect(wasCancelled)
    }
}
