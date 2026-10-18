import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRatingHandoffCoordinatorTests {
    @Test func ordinaryNavigationRunsImmediatelyWithoutConstructingARatingSession() {
        let coordinator = AppRatingHandoffCoordinator()
        var calls = 0
        coordinator.request { calls += 1 }
        #expect(calls == 1)
        #expect(coordinator.activeSessionID == nil)
        #expect(!coordinator.hasPendingRequest)
        #expect(!coordinator.isTransitioning)
    }

    @Test func successfulCheckpointWaitsForActualHostDisappearance() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let gate = ShellHandoffTestGate()
        defer { gate.finish(false) }
        let sessionID = UUID()
        var dismissed = 0
        var opened = 0
        #expect(coordinator.register(id: sessionID, close: { await gate.wait() }, dismiss: { dismissed += 1 }))

        coordinator.request { opened += 1 }
        try await dataSafetyEventually("Checkpoint did not start") { gate.started }
        #expect(coordinator.isTransitioning)
        #expect(opened == 0)
        #expect(dismissed == 0)
        gate.finish(true)
        try await dataSafetyEventually("Successful checkpoint did not dismiss host") { dismissed == 1 }
        #expect(opened == 0)
        #expect(coordinator.hasPendingRequest)
        coordinator.didDismiss(id: UUID())
        #expect(opened == 0)
        coordinator.didDismiss(id: sessionID)
        #expect(opened == 1)
        #expect(coordinator.activeSessionID == nil)
        #expect(!coordinator.hasPendingRequest)
        coordinator.didDismiss(id: sessionID)
        #expect(opened == 1)
    }

    @Test func failedCheckpointRetainsTheSameHostAndLatestRequestUntilRetrySucceeds() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let sessionID = UUID()
        var attempts = 0
        var dismissed = 0
        var opened: [String] = []
        coordinator.register(id: sessionID, close: {
            attempts += 1
            return attempts > 1
        }, dismiss: { dismissed += 1 })
        coordinator.request { opened.append("old") }
        try await dataSafetyEventually("Failed checkpoint did not retain request") { coordinator.checkpointFailed }
        #expect(coordinator.activeSessionID == sessionID)
        #expect(coordinator.hasPendingRequest)
        #expect(dismissed == 0)
        #expect(opened.isEmpty)
        coordinator.request { opened.append("latest") }
        try await dataSafetyEventually("Retry did not close the original host") { dismissed == 1 }
        #expect(attempts == 2)
        #expect(opened.isEmpty)
        coordinator.didDismiss(id: sessionID)
        #expect(opened == ["latest"])
    }

    @Test func secondHostCannotReplaceOneActiveSessionAndConcurrentRequestsShareOneCheckpoint() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let gate = ShellHandoffTestGate()
        defer { gate.finish(false) }
        let originalID = UUID()
        var closeCalls = 0
        var secondCloseCalls = 0
        var dismissed = false
        var opened = 0
        coordinator.register(id: originalID, close: {
            closeCalls += 1
            return await gate.wait()
        }, dismiss: { dismissed = true })
        let replaced = coordinator.register(id: UUID(), close: {
            secondCloseCalls += 1
            return true
        }, dismiss: {})
        #expect(!replaced)
        coordinator.request { opened = 1 }
        coordinator.request { opened = 2 }
        try await dataSafetyEventually("Shared checkpoint did not start") { gate.started }
        #expect(closeCalls == 1)
        #expect(secondCloseCalls == 0)
        gate.finish(true)
        try await dataSafetyEventually("Checkpoint did not finish") { dismissed }
        coordinator.didDismiss(id: originalID)
        #expect(opened == 2)
    }

    @Test func cancelDuringCheckpointKeepsHostAndDoesNotExecuteNavigation() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let gate = ShellHandoffTestGate()
        defer { gate.finish(false) }
        let sessionID = UUID()
        var dismissed = false
        var opened = false
        coordinator.register(id: sessionID, close: { await gate.wait() }, dismiss: { dismissed = true })
        coordinator.request { opened = true }
        try await dataSafetyEventually("Checkpoint did not start before cancellation") { gate.started }
        coordinator.cancelPending()
        gate.finish(true)
        try await dataSafetyEventually("Cancelled checkpoint did not finish") { !coordinator.isTransitioning }
        #expect(!dismissed)
        #expect(!opened)
        #expect(!coordinator.hasPendingRequest)
        #expect(coordinator.activeSessionID == sessionID)
    }

    @Test func unexpectedDisappearanceCannotReleaseAFailedCheckpoint() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let sessionID = UUID()
        var attempts = 0
        var opened = false
        coordinator.register(id: sessionID, close: {
            attempts += 1
            return attempts > 1
        }, dismiss: {})
        coordinator.request { opened = true }
        try await dataSafetyEventually("Checkpoint did not fail") { coordinator.checkpointFailed }
        coordinator.didDismiss(id: sessionID)
        #expect(!opened)
        #expect(coordinator.activeSessionID == sessionID)
        coordinator.retry()
        try await dataSafetyEventually("Retried original checkpoint did not release held action") { opened }
        #expect(attempts == 2)
        #expect(coordinator.activeSessionID == nil)
    }

    @Test func supersedingOrCancellingAHeldPushReleasesItsClaimExactlyOnce() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let gate = ShellHandoffTestGate()
        defer { gate.finish(false) }
        let inbox = AppPushInbox()
        let windowID = UUID()
        let request = try #require(inbox.enqueue(groupID: "a"))
        #expect(inbox.claim(windowID: windowID, isReady: true) == request)
        coordinator.register(id: UUID(), close: { await gate.wait() }, dismiss: {})
        var cancellations = 0
        var opened = false
        coordinator.request({ opened = true }, onCancel: {
            cancellations += 1
            inbox.release(windowID: windowID)
        })
        try await dataSafetyEventually("Push checkpoint did not start") { gate.started }
        coordinator.request({ opened = true })
        #expect(cancellations == 1)
        #expect(inbox.claim(windowID: UUID(), isReady: true) == request)
        coordinator.cancelPending()
        coordinator.cancelPending()
        gate.finish(true)
        try await dataSafetyEventually("Cancelled handoff did not finish") { !coordinator.isTransitioning }
        #expect(cancellations == 1)
        #expect(!opened)
    }

    @Test func cancelledFailedCheckpointReleasesAnAlreadyDisappearedHost() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let gate = ShellHandoffTestGate()
        defer { gate.finish(false) }
        let oldID = UUID()
        var opened = false
        coordinator.register(id: oldID, close: { await gate.wait() }, dismiss: {})
        coordinator.request { opened = true }
        try await dataSafetyEventually("Checkpoint did not start before context cancellation") { gate.started }

        coordinator.cancelPending()
        coordinator.didDismiss(id: oldID)
        gate.finish(false)
        try await dataSafetyEventually("Cancelled failed checkpoint did not end") { !coordinator.isTransitioning }

        #expect(!opened)
        #expect(!coordinator.checkpointFailed)
        #expect(coordinator.activeSessionID == nil)
        #expect(coordinator.register(id: UUID(), close: { true }, dismiss: {}))
    }

    @Test func cancellingAFailedRequestAfterUnexpectedDisappearanceReleasesItsRegistration() async throws {
        let coordinator = AppRatingHandoffCoordinator()
        let oldID = UUID()
        coordinator.register(id: oldID, close: { false }, dismiss: {})
        var opened = false
        coordinator.request { opened = true }
        try await dataSafetyEventually("Checkpoint did not fail before cancellation") { coordinator.checkpointFailed }
        coordinator.didDismiss(id: oldID)
        #expect(coordinator.activeSessionID == oldID)

        coordinator.cancelPending()

        #expect(!opened)
        #expect(coordinator.activeSessionID == nil)
        #expect(coordinator.register(id: UUID(), close: { true }, dismiss: {}))
    }
}

@MainActor
private final class ShellHandoffTestGate {
    private(set) var started = false
    private var continuation: CheckedContinuation<Bool, Never>?

    func wait() async -> Bool {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            started = true
        }
    }

    func finish(_ result: Bool) {
        let continuation = continuation
        self.continuation = nil
        continuation?.resume(returning: result)
    }
}
