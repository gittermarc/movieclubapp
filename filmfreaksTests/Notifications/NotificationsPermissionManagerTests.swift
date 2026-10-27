import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct NotificationsPermissionManagerTests {
    @Test func actualSettingsRetainEveryAuthorizationState() async throws {
        let states: [MovieNightNotificationAuthorization] = [
            .authorized, .provisional, .denied, .notDetermined, .ephemeral
        ]
        for authorization in states {
            var requests = 0
            let manager = NotificationsPermissionManager(settings: { authorization },
                requestAuthorization: { requests += 1; return true })
            #expect(manager.state == .notRead)
            let observed = try await manager.readAuthorization()
            #expect(observed == authorization)
            #expect(manager.state == .known(authorization))
            #expect(requests == 0)
        }
        #expect(MovieNightNotificationAuthorization.authorized.permitsScheduling)
        #expect(MovieNightNotificationAuthorization.provisional.permitsScheduling)
        #expect(MovieNightNotificationAuthorization.ephemeral.permitsScheduling)
        #expect(!MovieNightNotificationAuthorization.denied.permitsScheduling)
        #expect(!MovieNightNotificationAuthorization.notDetermined.permitsScheduling)
    }

    @Test func settingsFailureIsVisibleAndNeverInventsDenialOrPermission() async {
        var shouldFail = true
        let manager = NotificationsPermissionManager(settings: {
            if shouldFail { throw PermissionTestFailure.temporary }
            return .provisional
        }, requestAuthorization: { true })
        let failed = await manager.refreshSettings()
        #expect(failed == .failed(PermissionTestFailure.temporary.localizedDescription))
        shouldFail = false
        let recovered = await manager.refreshSettings()
        #expect(recovered == .known(.provisional))
    }

    @Test func successfulRequestCallbackStillUsesActualSettings() async {
        var requests = 0
        let manager = NotificationsPermissionManager(settings: { .denied },
            requestAuthorization: { requests += 1; return true })
        let observed = await manager.requestAuthorizationFromUserAction()
        #expect(requests == 1)
        #expect(observed == .known(.denied))
        #expect(manager.state == .known(.denied))
    }

    @Test func negativeRequestCallbackDoesNotOverrideActualGrant() async {
        let manager = NotificationsPermissionManager(settings: { .authorized },
            requestAuthorization: { false })
        let observed = await manager.requestAuthorizationFromUserAction()
        #expect(observed == .known(.authorized))
    }

    @Test func concurrentExplicitActionsShareOneNonCooperativeRequest() async {
        let request = PermissionTestGate<Bool>()
        let secondEntered = PermissionTestCheckpoint()
        var settingsReads = 0
        let manager = NotificationsPermissionManager(settings: {
            settingsReads += 1
            return .authorized
        }, requestAuthorization: { try await request.call() })
        let first = Task { await manager.requestAuthorizationFromUserAction() }
        await request.waitUntilStarted()
        let second = Task {
            secondEntered.arrive()
            return await manager.requestAuthorizationFromUserAction()
        }
        await secondEntered.wait()
        request.resolve(.success(true))
        let firstResult = await first.value
        let secondResult = await second.value
        #expect(request.calls == 1)
        #expect(settingsReads == 1)
        #expect(firstResult == .known(.authorized))
        #expect(secondResult == .known(.authorized))
    }

    @Test func concurrentSettingsReadersShareTheActualRead() async throws {
        let settings = PermissionTestGate<MovieNightNotificationAuthorization>()
        let secondEntered = PermissionTestCheckpoint()
        let manager = NotificationsPermissionManager(settings: { try await settings.call() },
            requestAuthorization: { true })
        let first = Task { try await manager.readAuthorization() }
        await settings.waitUntilStarted()
        let second = Task {
            secondEntered.arrive()
            return try await manager.readAuthorization()
        }
        await secondEntered.wait()
        settings.resolve(.success(.provisional))
        let firstResult = try await first.value
        let secondResult = try await second.value
        #expect(settings.calls == 1)
        #expect(firstResult == .provisional)
        #expect(secondResult == .provisional)
        #expect(manager.state == .known(.provisional))
    }

    @Test func everyCoalescedRefreshReturnsPublishedSettings() async {
        let settings = PermissionTestGate<MovieNightNotificationAuthorization>()
        let secondEntered = PermissionTestCheckpoint()
        let manager = NotificationsPermissionManager(settings: { try await settings.call() },
            requestAuthorization: { true })
        let first = Task { await manager.refreshSettings() }
        await settings.waitUntilStarted()
        let second = Task {
            secondEntered.arrive()
            return await manager.refreshSettings()
        }
        await secondEntered.wait()
        settings.resolve(.success(.authorized))
        let firstResult = await first.value
        let secondResult = await second.value
        #expect(settings.calls == 1)
        #expect(firstResult == .known(.authorized))
        #expect(secondResult == .known(.authorized))
    }

    @Test func oldHeldReadCannotPublishOverFreshPostPromptSettings() async throws {
        let oldSettings = PermissionTestGate<MovieNightNotificationAuthorization>()
        var reads = 0
        let manager = NotificationsPermissionManager(settings: {
            reads += 1
            if reads == 1 { return try await oldSettings.call() }
            return .authorized
        }, requestAuthorization: { true })
        let oldRead = Task { try await manager.readAuthorization() }
        await oldSettings.waitUntilStarted()
        let fresh = await manager.requestAuthorizationFromUserAction()
        #expect(fresh == .known(.authorized))
        oldSettings.resolve(.success(.denied))
        do {
            _ = try await oldRead.value
            Issue.record("A superseded settings read must not grant an old authorization value.")
        } catch {
            // The obsolete caller loses its right as well as publication.
        }
        #expect(reads == 2)
        #expect(manager.state == .known(.authorized))
    }

    @Test func authorizationErrorRemainsVisibleEvenWhenSettingsCanBeRead() async {
        var reads = 0
        let manager = NotificationsPermissionManager(settings: {
            reads += 1
            return .authorized
        }, requestAuthorization: { throw PermissionTestFailure.temporary })
        let observed = await manager.requestAuthorizationFromUserAction()
        #expect(reads == 1)
        #expect(observed == .known(.authorized))
        #expect(manager.authorizationRequestIssue == PermissionTestFailure.temporary.localizedDescription)
        let refreshed = await manager.refreshSettings()
        #expect(refreshed == .known(.authorized))
    }
}

private nonisolated enum PermissionTestFailure: Error, LocalizedError {
    case temporary
    var errorDescription: String? { "Kontrollierter vorübergehender Lesefehler" }
}

/// Continuations intentionally ignore Task cancellation, matching held OS IO.
@MainActor
private final class PermissionTestGate<Value: Sendable> {
    private(set) var calls = 0
    private var continuations: [CheckedContinuation<Value, Error>] = []
    private var started: [CheckedContinuation<Void, Never>] = []

    func call() async throws -> Value {
        calls += 1
        return try await withCheckedThrowingContinuation { continuation in
            continuations.append(continuation)
            let waiting = started
            started.removeAll()
            for waiter in waiting { waiter.resume() }
        }
    }

    func waitUntilStarted() async {
        if calls > 0 { return }
        await withCheckedContinuation { started.append($0) }
    }

    func resolve(_ result: Result<Value, Error>) {
        let waiting = continuations
        continuations.removeAll()
        for continuation in waiting { continuation.resume(with: result) }
    }
}

@MainActor
private final class PermissionTestCheckpoint {
    private var arrived = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func arrive() {
        arrived = true
        let continuations = waiting
        waiting.removeAll()
        for continuation in continuations { continuation.resume() }
    }

    func wait() async {
        if arrived { return }
        await withCheckedContinuation { waiting.append($0) }
    }
}
