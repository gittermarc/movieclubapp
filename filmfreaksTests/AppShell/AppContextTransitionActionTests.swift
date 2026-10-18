import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppContextTransitionActionTests {
    @Test func aSecondHandoffProtectsAnEditorOpenedDuringACloudMutation() async throws {
        let registry = AppWindowRatingHandoffs(), editor = AppRatingHandoffCoordinator()
        let gate = SnapshotBuildTestGate(), dismissal = TestEventCounter()
        let window = UUID(), session = UUID()
        registry.register(windowID: window, coordinator: editor)
        let transition = AppContextTransitionAction(cancellable: { operation, onCancel in
            registry.request(operation, onCancel: onCancel)
        })
        var cleanupCount = 0
        var cloudWork: Task<Void, Never>?
        var editorCanClose = false
        defer { gate.release(); cloudWork?.cancel(); registry.unregister(windowID: window) }

        transition {
            cloudWork = Task { @MainActor in
                await gate.wait()
                transition({ cleanupCount += 1 }, onCancel: {
                    Issue.record("A held checkpoint should stay retryable")
                })
            }
        }
        try await dataSafetyEventually("The cloud mutation never reached its controlled suspension") { gate.isHolding }
        editor.register(id: session, close: { editorCanClose }, dismiss: { dismissal.increment() })
        gate.release()
        try await dataSafetyEventually("The second handoff did not find the newly opened editor") { editor.checkpointFailed }
        #expect(cleanupCount == 0 && editor.activeSessionID == session)

        editorCanClose = true
        editor.retry()
        try await dismissal.wait()
        #expect(cleanupCount == 0)
        editor.didDismiss(id: session)
        #expect(cleanupCount == 1)
        editor.didDismiss(id: session)
        #expect(cleanupCount == 1)
    }

    @Test func cancelledPostMutationHandoffClearsBusyStateWithoutDeletingLocalData() async throws {
        let registry = AppWindowRatingHandoffs(), editor = AppRatingHandoffCoordinator()
        let window = UUID(), session = UUID()
        registry.register(windowID: window, coordinator: editor)
        editor.register(id: session, close: { false }, dismiss: {})
        let transition = AppContextTransitionAction(cancellable: { operation, onCancel in
            registry.request(operation, onCancel: onCancel)
        })
        var isPerformingAction = true, localDataExists = true, cancellations = 0
        transition({
            localDataExists = false
            isPerformingAction = false
        }, onCancel: {
            isPerformingAction = false
            cancellations += 1
        })
        try await dataSafetyEventually("The new editor never retained its failed checkpoint") { editor.checkpointFailed }
        #expect(localDataExists && isPerformingAction)

        editor.cancelPending()
        editor.cancelPending()

        #expect(localDataExists && !isPerformingAction)
        #expect(cancellations == 1 && editor.activeSessionID == session)
    }
}
