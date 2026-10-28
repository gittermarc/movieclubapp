import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderEditorPermissionTests {
    @Test func consentIsOnlyRequestedByExplicitActionWhileNotDetermined() async throws {
        let f = try ReminderUIFixture()
        var authorization: MovieNightNotificationAuthorization = .notDetermined
        var prompts = 0
        let permissions = NotificationsPermissionManager(settings: { authorization }, requestAuthorization: {
            prompts += 1
            authorization = .authorized
            return true
        })
        var services = f.services
        services.permissions = permissions
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: services)
        await model.refreshSettings()
        #expect(model.permissionState == .known(.notDetermined))
        #expect(prompts == 0)
        #expect(try f.preferences.snapshot().isEmpty)
        await model.requestPermission()
        #expect(prompts == 1)
        #expect(model.permissionState == .known(.authorized))
        await model.requestPermission()
        #expect(prompts == 1)
        #expect(try f.preferences.snapshot().isEmpty)
        await f.reconciler.waitUntilIdle()
    }

    @Test func denialAndTemporarySettingsFailureNeverStartAPromptLoop() async throws {
        let f = try ReminderUIFixture()
        var fails = false
        var prompts = 0
        let permissions = NotificationsPermissionManager(settings: {
            if fails { throw MovieNightNotificationClientError.unavailable }
            return .denied
        }, requestAuthorization: { prompts += 1; return true })
        var services = f.services
        services.permissions = permissions
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: services)
        await model.requestPermission()
        #expect(model.permissionState == .known(.denied))
        #expect(prompts == 0)
        fails = true
        await model.requestPermission()
        guard case .failed = model.permissionState else {
            Issue.record("A temporary settings read error must stay distinct from denial")
            return
        }
        #expect(prompts == 0)
        #expect(try f.preferences.snapshot().isEmpty)
        await f.reconciler.waitUntilIdle()
    }

    @Test func returningToTheFormUsesNewActualSettings() async throws {
        let f = try ReminderUIFixture()
        var authorization: MovieNightNotificationAuthorization = .denied
        let permissions = NotificationsPermissionManager(settings: { authorization },
            requestAuthorization: { true })
        var services = f.services
        services.permissions = permissions
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: services)
        await model.refreshSettings()
        #expect(model.permissionState == .known(.denied))
        authorization = .provisional
        await model.refreshSettings()
        #expect(model.permissionState == .known(.provisional))
        await f.reconciler.waitUntilIdle()
    }

    @Test func lateSettingsCannotPublishOrReconcileForAnInvalidProfile() async throws {
        let f = try ReminderUIFixture()
        let gate = ReminderUIPermissionGate()
        let permissions = NotificationsPermissionManager(settings: { await gate.read() },
            requestAuthorization: { true })
        var services = f.services
        services.permissions = permissions
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: services)
        let refresh = Task { await model.refreshSettings() }
        await gate.waitForRead()
        f.admission.invalidate()
        model.invalidate()
        gate.finish(.authorized)
        await refresh.value
        #expect(model.permissionState == .notRead)
        #expect(model.feedback == nil)
        #expect(f.reconcileRequests == 0)
        #expect(try f.preferences.snapshot().isEmpty)
    }
}

@MainActor
private final class ReminderUIPermissionGate {
    private var continuation: CheckedContinuation<MovieNightNotificationAuthorization, Never>?
    private var started: [CheckedContinuation<Void, Never>] = []

    func read() async -> MovieNightNotificationAuthorization {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            let waiters = started
            started.removeAll()
            for waiter in waiters { waiter.resume() }
        }
    }

    func waitForRead() async {
        if continuation != nil { return }
        await withCheckedContinuation { started.append($0) }
    }

    func finish(_ value: MovieNightNotificationAuthorization) {
        let current = continuation
        continuation = nil
        current?.resume(returning: value)
    }
}
