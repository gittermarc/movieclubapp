import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowWindowTests {
    @Test func doubleTapAndTwoWindowsJoinOneStableOperation() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let first = try f.request()
        let second = try f.request()
        #expect(first.intent.id != second.intent.id)
        f.control.holdAt = .intent
        let firstAction = Task { await f.coordinator.complete(first) }
        try await dataSafetyEventually("Die erste Fensteraktion muss ihre Absicht sichern.") { f.control.stepGate.isHolding }
        let secondAction = Task { await f.coordinator.complete(second) }
        let repeatedAction = Task { await f.coordinator.complete(first) }
        f.control.stepGate.release()
        let results = await [firstAction.value, secondAction.value, repeatedAction.value]
        #expect(results.allSatisfy { $0.isLocallyComplete && $0.operationID == first.intent.id })
        #expect(try f.journal.entries().count == 1)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.control.reached.filter { $0 == .movie }.count == 1)
        let laterSecondWindow = await f.coordinator.complete(second)
        #expect(laterSecondWindow.isLocallyComplete && laterSecondWindow.operationID == first.intent.id)
        #expect(f.nights.activityByGroup[f.group, default: []].isEmpty)
        await f.cleanup()
    }

    @Test func differentInputCannotReplaceAnotherWindowsAcceptedIntention() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let first = try f.request()
        let second = try f.request(location: "Andere Eingabe")
        f.control.holdAt = .intent
        let action = Task { await f.coordinator.complete(first) }
        try await dataSafetyEventually("Der erste Auftrag muss angenommen sein.") { f.control.stepGate.isHolding }
        let rejected = await f.coordinator.complete(second)
        #expect(rejected.status == .conflict)
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.isLocallyComplete && result.operationID == first.intent.id)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.watchedLocation == "Bestätigter Ort")
        await f.cleanup()
    }

    @Test func allExistingWindowsMustConfirmActualDismissalBeforeAcceptance() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let first = AppRatingHandoffCoordinator()
        let second = AppRatingHandoffCoordinator()
        let firstID = UUID(), secondID = UUID()
        let firstDismiss = TestEventCounter(), secondDismiss = TestEventCounter()
        first.register(id: firstID, close: { true }, dismiss: { firstDismiss.increment() })
        second.register(id: secondID, close: { true }, dismiss: { secondDismiss.increment() })
        f.handoffs.register(windowID: UUID(), coordinator: first)
        f.handoffs.register(windowID: UUID(), coordinator: second)
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await firstDismiss.wait()
        try await secondDismiss.wait()
        #expect(try f.journal.entries().isEmpty)
        first.didDismiss(id: firstID)
        #expect(try f.journal.entries().isEmpty)
        second.didDismiss(id: secondID)
        let result = await action.value
        #expect(result.isLocallyComplete)
        await f.cleanup()
    }

    @Test func failedCheckpointAndPrematureDisappearanceCannotBypassTheOriginalEditor() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let host = AppRatingHandoffCoordinator()
        let id = UUID()
        var canClose = false
        let dismiss = TestEventCounter()
        host.register(id: id, close: { canClose }, dismiss: { dismiss.increment() })
        f.handoffs.register(windowID: UUID(), coordinator: host)
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der fehlgeschlagene Checkpoint muss im bisherigen Host pausieren.") { host.checkpointFailed }
        host.didDismiss(id: id)
        #expect(try f.journal.entries().isEmpty)
        #expect(host.activeSessionID == id)
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(dismiss.value == 0)
        canClose = true
        host.retry()
        let result = await action.value
        #expect(result.isLocallyComplete)
        #expect(host.activeSessionID == nil)
        await f.cleanup()
    }

    @Test func cancellingAFailedCheckpointReturnsATypedRecoverableResultWithoutAcceptance() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let host = AppRatingHandoffCoordinator()
        host.register(id: UUID(), close: { false }, dismiss: {})
        f.handoffs.register(windowID: UUID(), coordinator: host)
        let action = Task { await f.coordinator.complete(try f.request()) }
        try await dataSafetyEventually("Der Checkpoint muss vor Abbruch fehlgeschlagen sein.") { host.checkpointFailed }
        host.cancelPending()
        let result = try await action.value
        #expect(result.status == .recoverableFailure && result.boundary == .checkpoint)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }

    @Test func anEditorOpenedAfterIntentAcceptanceStillGatesTheActualMovieMutation() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.control.holdAt = .intent
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Die Absicht muss vor dem neuen Editor gesichert sein.") { f.control.stepGate.isHolding }
        let host = AppRatingHandoffCoordinator()
        host.register(id: UUID(), close: { false }, dismiss: {})
        f.handoffs.register(windowID: UUID(), coordinator: host)
        f.control.stepGate.release()
        try await dataSafetyEventually("Der inzwischen geöffnete Editor muss vor der Filmänderung gesichert werden.") { host.checkpointFailed }
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        #expect(try f.journal.entries()[request.intent.key]?.stage == .accepted)
        host.cancelPending()
        let result = await action.value
        #expect(result.status == .recoverableFailure && result.boundary == .checkpoint)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        await f.cleanup()
    }
}
