import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryTestSupportTests {
    @Test func cancellingAHeldReadFinishesTheTestTaskAndAllowsAnotherRequest() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "recovery-cancellation")
        let loader = CacheRecoveryTestLoader(defaults: suite.defaults)
        loader.holdRead = true
        var completed = false
        var wasCancelled = false
        let read = Task { @MainActor in
            defer { completed = true }
            do {
                _ = try await loader.fetchFullSnapshot(forGroupId: "cancelled-test-request")
            } catch is CancellationError {
                wasCancelled = true
            } catch {
                Issue.record("Unexpected recovery test transport error: \(error)")
            }
        }
        defer { read.cancel(); loader.cancelPendingRead() }
        try await loader.waitForRequest()
        read.cancel()
        try await dataSafetyEventually("Cancelling a held recovery test read must release its consumer.") {
            completed
        }
        await read.value
        #expect(wasCancelled)

        loader.holdRead = false
        let next = try await loader.fetchFullSnapshot(forGroupId: "next-test-request")
        #expect(next.entries.isEmpty)
        #expect(loader.requestedGroups == ["cancelled-test-request", "next-test-request"])
    }
}
