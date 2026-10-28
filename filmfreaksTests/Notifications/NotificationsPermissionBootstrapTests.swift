import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct NotificationsPermissionBootstrapTests {
    @Test func firstBootstrapReadsSettingsAndKeepsAPNsWithoutPrompting() async {
        var prompts = 0
        var reads = 0
        var effects: [String] = []
        let manager = NotificationsPermissionManager(settings: {
            reads += 1
            return .notDetermined
        }, requestAuthorization: {
            prompts += 1
            return true
        })
        let first = manager.bootstrapIfNeeded(installDelegate: { effects.append("delegate") },
            registerForRemoteNotifications: { effects.append("apns") })
        await first?.value
        let duplicate = manager.bootstrapIfNeeded(installDelegate: { effects.append("duplicate") },
            registerForRemoteNotifications: { effects.append("duplicate") })
        #expect(duplicate == nil)
        #expect(effects == ["delegate", "apns"])
        #expect(reads == 1)
        #expect(prompts == 0)
        #expect(manager.state == .known(.notDetermined))

        _ = await manager.requestAuthorizationFromUserAction()
        #expect(prompts == 1)
        #expect(reads == 2)
    }

    @Test func failedBootstrapReadDoesNotPromptOrSuppressAPNsAndCanRefresh() async {
        var shouldFail = true
        var registrations = 0
        var prompts = 0
        let manager = NotificationsPermissionManager(settings: {
            if shouldFail { throw BootstrapFailure.unavailable }
            return .denied
        }, requestAuthorization: {
            prompts += 1
            return true
        })
        let task = manager.bootstrapIfNeeded(installDelegate: {},
            registerForRemoteNotifications: { registrations += 1 })
        await task?.value
        #expect(manager.state == .failed(BootstrapFailure.unavailable.localizedDescription))
        #expect(registrations == 1)
        #expect(prompts == 0)
        shouldFail = false
        let refreshed = await manager.refreshSettings()
        #expect(refreshed == .known(.denied))
        #expect(prompts == 0)
    }
}

private nonisolated enum BootstrapFailure: Error, LocalizedError {
    case unavailable
    var errorDescription: String? { "Kontrollierter Settingsfehler beim Start" }
}
