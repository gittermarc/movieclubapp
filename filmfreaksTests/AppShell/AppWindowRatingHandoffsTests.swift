import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppWindowRatingHandoffsTests {
    @Test func pushWaitsForEveryWindowsExistingEditorAndFailureCanRetryInThatEditor() async throws {
        let inbox = AppPushInbox()
        let first = AppRatingHandoffCoordinator()
        let second = AppRatingHandoffCoordinator()
        let firstWindow = UUID()
        let secondWindow = UUID()
        let firstSession = UUID()
        let secondSession = UUID()
        let firstDismissal = TestEventCounter()
        let secondDismissal = TestEventCounter()
        var secondCanClose = false
        first.register(id: firstSession, close: { true }, dismiss: { firstDismissal.increment() })
        second.register(id: secondSession, close: { secondCanClose }, dismiss: { secondDismissal.increment() })
        inbox.handoffs.register(windowID: firstWindow, coordinator: first)
        inbox.handoffs.register(windowID: secondWindow, coordinator: second)
        let request = try #require(inbox.enqueue(groupID: "target"))
        #expect(inbox.claim(windowID: firstWindow, isReady: true) == request)
        var opened = 0
        #expect(inbox.handoffForPush(request: request, windowID: firstWindow, then: {
            opened += 1
            inbox.complete(requestID: request.id, windowID: firstWindow)
        }, onCancel: { Issue.record("A retry must retain the shared handoff") }))
        try await firstDismissal.wait()
        try await dataSafetyEventually("Other window's failed checkpoint was not held") { second.checkpointFailed }
        first.didDismiss(id: firstSession)
        #expect(opened == 0)
        #expect(second.activeSessionID == secondSession)
        #expect(inbox.pendingCount == 1)

        secondCanClose = true
        second.retry()
        try await secondDismissal.wait()
        #expect(opened == 0)
        second.didDismiss(id: secondSession)
        #expect(opened == 1)
        #expect(inbox.pendingCount == 0)
        second.didDismiss(id: secondSession)
        #expect(opened == 1)
    }

    @Test func cancellingOneWindowCancelsAllPendingHandoffsAndPausesThePushProcessWide() async throws {
        let inbox = AppPushInbox()
        let first = AppRatingHandoffCoordinator()
        let second = AppRatingHandoffCoordinator()
        let firstWindow = UUID()
        let secondWindow = UUID()
        first.register(id: UUID(), close: { false }, dismiss: {})
        second.register(id: UUID(), close: { false }, dismiss: {})
        inbox.handoffs.register(windowID: firstWindow, coordinator: first)
        inbox.handoffs.register(windowID: secondWindow, coordinator: second)
        let request = try #require(inbox.enqueue(groupID: "target"))
        #expect(inbox.claim(windowID: firstWindow, isReady: true) == request)
        var opened = false
        var cancellations = 0
        inbox.handoffForPush(request: request, windowID: firstWindow, then: { opened = true }, onCancel: {
            cancellations += 1
            inbox.release(windowID: firstWindow, pauseDelivery: true)
        })
        try await dataSafetyEventually("Both failed checkpoints must be registered") {
            first.checkpointFailed && second.checkpointFailed
        }

        second.cancelPending()

        #expect(cancellations == 1)
        #expect(!first.hasPendingRequest)
        #expect(!second.hasPendingRequest)
        #expect(!opened)
        #expect(inbox.deliveryPaused)
        #expect(inbox.claim(windowID: secondWindow, isReady: true) == nil)
        first.cancelPending()
        #expect(cancellations == 1)
    }

    @Test func anEditorOpenedWhileAnotherWindowWaitsJoinsBeforeSharedContextChanges() async throws {
        let registry = AppWindowRatingHandoffs()
        let first = AppRatingHandoffCoordinator()
        let second = AppRatingHandoffCoordinator()
        let firstSession = UUID()
        let secondSession = UUID()
        let firstDismissal = TestEventCounter()
        let secondDismissal = TestEventCounter()
        first.register(id: firstSession, close: { true }, dismiss: { firstDismissal.increment() })
        registry.register(windowID: UUID(), coordinator: first)
        registry.register(windowID: UUID(), coordinator: second)
        var opened = false
        registry.request { opened = true }
        try await firstDismissal.wait()

        second.register(id: secondSession, close: { true }, dismiss: { secondDismissal.increment() })
        first.didDismiss(id: firstSession)
        try await secondDismissal.wait()

        #expect(!opened)
        second.didDismiss(id: secondSession)
        #expect(opened)
    }

    @Test func disappearingParticipantCancelsTheSharedTransitionOnce() async throws {
        let registry = AppWindowRatingHandoffs()
        let coordinator = AppRatingHandoffCoordinator()
        let window = UUID()
        coordinator.register(id: UUID(), close: { false }, dismiss: {})
        registry.register(windowID: window, coordinator: coordinator)
        var opened = false
        var cancellations = 0
        registry.request({ opened = true }, onCancel: { cancellations += 1 })
        try await dataSafetyEventually("Window checkpoint did not fail") { coordinator.checkpointFailed }

        registry.unregister(windowID: window)
        registry.unregister(windowID: window)

        #expect(!opened)
        #expect(cancellations == 1)
        #expect(!coordinator.hasPendingRequest)
    }

    @Test func localInboxesDoNotCoordinateUnrelatedFixturesAndLostClaimsCannotNavigate() throws {
        let first = AppPushInbox()
        let second = AppPushInbox()
        let blocked = AppRatingHandoffCoordinator()
        blocked.register(id: UUID(), close: { false }, dismiss: {})
        first.handoffs.register(windowID: UUID(), coordinator: blocked)
        let window = UUID()
        let request = try #require(second.enqueue(groupID: "a"))
        #expect(second.claim(windowID: window, isReady: true) == request)
        var opened = 0
        #expect(!second.handoffForPush(request: request, windowID: UUID(), then: { opened += 1 }, onCancel: {}))
        #expect(opened == 0)
        #expect(second.handoffForPush(request: request, windowID: window, then: { opened += 1 }, onCancel: {}))
        #expect(opened == 1)
        #expect(!blocked.hasPendingRequest)
    }

    @Test func releasingTheClaimingWindowCancelsAnotherWindowsInFlightCheckpoint() async throws {
        let inbox = AppPushInbox()
        let editor = AppRatingHandoffCoordinator()
        let editorWindow = UUID()
        let claimingWindow = UUID()
        let gate = WindowCheckpointGate()
        defer { gate.finish(false) }
        var dismissed = false
        editor.register(id: UUID(), close: { await gate.wait() }, dismiss: { dismissed = true })
        inbox.handoffs.register(windowID: editorWindow, coordinator: editor)
        let request = try #require(inbox.enqueue(groupID: "target"))
        #expect(inbox.claim(windowID: claimingWindow, isReady: true) == request)
        var opened = false
        var cancelled = 0
        inbox.handoffForPush(request: request, windowID: claimingWindow,
                             then: { opened = true }, onCancel: { cancelled += 1 })
        try await dataSafetyEventually("Other window checkpoint did not start") { gate.started }

        inbox.release(windowID: claimingWindow)
        gate.finish(true)
        try await dataSafetyEventually("Released push checkpoint did not finish") { !editor.isTransitioning }

        #expect(cancelled == 1)
        #expect(!opened)
        #expect(!dismissed)
        #expect(!editor.hasPendingRequest)
        #expect(inbox.claim(windowID: UUID(), isReady: true) == request)
    }
}

@MainActor
private final class WindowCheckpointGate {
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
