import Combine
import Foundation
internal import UIKit
import UserNotifications

nonisolated enum NotificationsPermissionState: Equatable, Sendable {
    case notRead
    case known(MovieNightNotificationAuthorization)
    case failed(String)
}

/// Bootstrap reads settings without prompting. Only an explicit UI action may
/// request authorization; actual settings always decide scheduling access.
@MainActor
final class NotificationsPermissionManager: ObservableObject {
    static let shared = NotificationsPermissionManager(settings: {
        guard DataSafetyRuntime.allowsLiveServices else { throw MovieNightNotificationClientError.unavailable }
        let value = await UNUserNotificationCenter.current().notificationSettings()
        guard DataSafetyRuntime.allowsLiveServices else { throw MovieNightNotificationClientError.unavailable }
        switch value.authorizationStatus {
        case .authorized: return .authorized
        case .provisional: return .provisional
        case .denied: return .denied
        case .notDetermined: return .notDetermined
        case .ephemeral: return .ephemeral
        @unknown default: throw MovieNightNotificationClientError.unavailable
        }
    }, requestAuthorization: {
        guard DataSafetyRuntime.allowsLiveServices else { throw MovieNightNotificationClientError.unavailable }
        return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
    })

    @Published private(set) var state: NotificationsPermissionState = .notRead
    @Published private(set) var authorizationRequestIssue: String?
    private let settingsAction: @MainActor () async throws -> MovieNightNotificationAuthorization
    private let requestAuthorizationAction: @MainActor () async throws -> Bool
    private var didBootstrapThisLaunch = false
    private var settingsFlight: (id: UUID, task: Task<MovieNightNotificationAuthorization, Error>)?
    private var currentSettingsID: UUID?
    private var authorizationTask: Task<NotificationsPermissionState, Never>?
    private var authorizationEffect: Task<Result<Bool, Error>, Never>?

    init(settings: @escaping @MainActor () async throws -> MovieNightNotificationAuthorization,
         requestAuthorization: @escaping @MainActor () async throws -> Bool) {
        settingsAction = settings
        requestAuthorizationAction = requestAuthorization
    }

    func bootstrapIfNeeded(application: UIApplication, delegate: UNUserNotificationCenterDelegate) {
        guard DataSafetyRuntime.allowsLiveServices else { return }
        bootstrapIfNeeded(installDelegate: {
            UNUserNotificationCenter.current().delegate = delegate
        }, registerForRemoteNotifications: {
            application.registerForRemoteNotifications()
        })
    }

    /// Injection seam keeps startup policy testable without UIApplication,
    /// system dialogs, productive Defaults or a notification-center instance.
    @discardableResult
    func bootstrapIfNeeded(installDelegate: @MainActor () -> Void,
                           registerForRemoteNotifications: @MainActor () -> Void) -> Task<Void, Never>? {
        guard !didBootstrapThisLaunch else { return nil }
        didBootstrapThisLaunch = true
        installDelegate()
        registerForRemoteNotifications()
        return Task {
            _ = await refreshSettings()
        }
    }

    /// Never prompts. Concurrent reads share the actual settings operation.
    func readAuthorization() async throws -> MovieNightNotificationAuthorization {
        let flight: (id: UUID, task: Task<MovieNightNotificationAuthorization, Error>)
        if let existing = settingsFlight {
            flight = existing
        } else {
            let id = UUID()
            let action = settingsAction
            flight = (id, Task { try await action() })
            settingsFlight = flight
            currentSettingsID = id
        }
        do {
            let value = try await flight.task.value
            guard currentSettingsID == flight.id else { throw NotificationsPermissionReadError.superseded }
            if settingsFlight?.id == flight.id {
                settingsFlight = nil
                publish(.known(value))
            }
            return value
        } catch {
            if settingsFlight?.id == flight.id {
                settingsFlight = nil
                publish(.failed(error.localizedDescription))
            }
            throw error
        }
    }

    @discardableResult
    func refreshSettings() async -> NotificationsPermissionState {
        _ = try? await readAuthorization()
        return state
    }

    /// The UI must invoke this only from an explicit user action. Its Bool
    /// callback is deliberately not treated as settings or successful planning.
    @discardableResult
    func requestAuthorizationFromUserAction() async -> NotificationsPermissionState {
        if let authorizationTask { return await authorizationTask.value }
        let task = Task { @MainActor [self] in
            _ = await requestSystemAuthorization()
            return await refreshSettings()
        }
        authorizationTask = task
        let result = await task.value
        authorizationTask = nil
        return result
    }

    private func requestSystemAuthorization() async -> Result<Bool, Error> {
        if let authorizationEffect { return await authorizationEffect.value }
        let task = Task { @MainActor [self] in
            authorizationRequestIssue = nil
            let result: Result<Bool, Error>
            do { result = .success(try await requestAuthorizationAction()) }
            catch {
                authorizationRequestIssue = error.localizedDescription
                result = .failure(error)
            }
            // A read begun before/during the prompt loses both publication and
            // return rights. The callback Bool is never treated as permission.
            settingsFlight = nil
            currentSettingsID = nil
            return result
        }
        authorizationEffect = task
        let result = await task.value
        authorizationEffect = nil
        return result
    }

    private func publish(_ value: NotificationsPermissionState) {
        if state != value { state = value }
    }
}

private nonisolated enum NotificationsPermissionReadError: Error, LocalizedError {
    case superseded

    var errorDescription: String? {
        "Die Berechtigung wurde inzwischen erneut geprüft."
    }
}
