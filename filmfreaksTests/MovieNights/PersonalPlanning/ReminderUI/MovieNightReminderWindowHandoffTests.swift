import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderWindowHandoffTests {
    @Test func reminderWaitsForEveryActualWindowEndIncludingANewEditor() async throws {
        let f = try ReminderUIFixture()
        let registry = AppWindowRatingHandoffs()
        let local = AppRatingHandoffCoordinator()
        let remote = AppRatingHandoffCoordinator()
        let late = AppRatingHandoffCoordinator()
        registry.register(windowID: UUID(), coordinator: local)
        registry.register(windowID: UUID(), coordinator: remote)
        registry.register(windowID: UUID(), coordinator: late)
        let remoteID = UUID()
        var remoteDismissed = false
        #expect(remote.register(id: remoteID, close: { true }, dismiss: { remoteDismissed = true }))
        let transition = AppContextTransitionAction(cancellable: { operation, cancel in
            registry.request(operation, onCancel: cancel)
        })
        let presenter = MovieNightReminderPresentationModel()
        presenter.request(admission: f.admission, services: f.services, handoff: local,
            contextTransition: transition)
        try await dataSafetyEventually("Remote rating did not reach its dismissal boundary") { remoteDismissed }
        #expect(presenter.presentation == nil)
        let lateID = UUID()
        var lateDismissed = false
        #expect(late.register(id: lateID, close: { true }, dismiss: { lateDismissed = true }))
        remote.didDismiss(id: remoteID)
        try await dataSafetyEventually("Late rating editor was not included in the shared handoff") { lateDismissed }
        #expect(presenter.presentation == nil)
        late.didDismiss(id: lateID)
        let token = try #require(presenter.presentation?.id)
        presenter.editorDidAppear(token: token)
        #expect(local.activeSessionID == token)
        #expect(try f.preferences.snapshot().isEmpty)
        presenter.requestDismissal()
        presenter.didDismiss(token: token)
        #expect(local.activeSessionID == nil)
    }
}
