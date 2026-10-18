import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CloudRefreshCompletionTests {
    @Test func waitersJoinActualCompletionAndCancellationDoesNotFinishOtherConsumers() async throws {
        let completion = CloudRefreshCompletion(), entered = TestEventCounter()
        var firstReturned = false, secondReturned = false
        let first = Task { @MainActor in
            entered.increment()
            let value = await completion.wait()
            firstReturned = true
            return value
        }
        let second = Task { @MainActor in
            entered.increment()
            let value = await completion.wait()
            secondReturned = true
            return value
        }
        try await entered.wait(for: 2)
        #expect(!firstReturned && !secondReturned)
        first.cancel()
        let cancelled = await first.value
        #expect(!cancelled)
        #expect(!secondReturned)
        completion.finish()
        let completed = await second.value
        #expect(completed)
        #expect(firstReturned && secondReturned)
        completion.finish()
    }
}
