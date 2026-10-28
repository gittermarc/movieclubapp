import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarWindowHandoffTests {
    @Test func calendarSecuresOtherWindowsIncludingAnEditorOpenedWhileClosing() async throws {
        let registry = AppWindowRatingHandoffs()
        let local = AppRatingHandoffCoordinator()
        let first = AppRatingHandoffCoordinator()
        let late = AppRatingHandoffCoordinator()
        registry.register(windowID: UUID(), coordinator: local)
        registry.register(windowID: UUID(), coordinator: first)
        registry.register(windowID: UUID(), coordinator: late)
        let firstID = UUID()
        var firstDismissals = 0
        #expect(first.register(id: firstID, close: { true }, dismiss: { firstDismissals += 1 }))
        let transition = AppContextTransitionAction(cancellable: { operation, onCancel in
            registry.request(operation, onCancel: onCancel)
        })
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: admission, history: calendarPresentationHistory(),
            factory: probe.factory, handoff: local, contextTransition: transition,
            now: { Date(timeIntervalSince1970: 1_900_000_000) })
        try await dataSafetyEventually("Other window did not request its actual rating dismissal") { firstDismissals == 1 }
        #expect(probe.tokens.isEmpty)
        #expect(model.presentation == nil)
        #expect(model.isBusy)

        let lateID = UUID()
        var lateDismissals = 0
        #expect(late.register(id: lateID, close: { true }, dismiss: { lateDismissals += 1 }))
        first.didDismiss(id: firstID)
        try await dataSafetyEventually("Newly opened window was not joined by the existing registry") { lateDismissals == 1 }
        #expect(probe.tokens.isEmpty)
        late.didDismiss(id: lateID)
        let calendarID = try #require(model.presentation?.id)
        #expect(probe.tokens == [calendarID])
        #expect(local.activeSessionID == calendarID)
        model.editorDidAppear(token: calendarID)
        probe.report(.cancelled, for: calendarID)
        model.didDismiss(token: calendarID)
        #expect(local.activeSessionID == nil)
    }

    @Test func failedRemoteCheckpointAndRetiredSourceCannotCreateACalendarEditor() async throws {
        let registry = AppWindowRatingHandoffs()
        let local = AppRatingHandoffCoordinator()
        let remote = AppRatingHandoffCoordinator()
        registry.register(windowID: UUID(), coordinator: local)
        registry.register(windowID: UUID(), coordinator: remote)
        let ratingID = UUID()
        var permitsClose = false
        var dismissals = 0
        #expect(remote.register(id: ratingID, close: { permitsClose }, dismiss: { dismissals += 1 }))
        let transition = AppContextTransitionAction(cancellable: { operation, onCancel in
            registry.request(operation, onCancel: onCancel)
        })
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: admission, history: calendarPresentationHistory(),
            factory: probe.factory, handoff: local, contextTransition: transition,
            now: { Date(timeIntervalSince1970: 1_900_000_000) })
        try await dataSafetyEventually("Failed checkpoint did not stay paused") { remote.checkpointFailed }
        #expect(probe.tokens.isEmpty)
        #expect(dismissals == 0)
        admission.invalidate()
        #expect(!model.isBusy)
        permitsClose = true
        remote.retry()
        try await dataSafetyEventually("Explicit remote retry did not request dismissal") { dismissals == 1 }
        #expect(probe.tokens.isEmpty)
        remote.didDismiss(id: ratingID)
        #expect(model.presentation == nil)
        #expect(probe.tokens.isEmpty)
        #expect(local.activeSessionID == nil)
    }
}
