#if DEBUG
import Combine
import Foundation

/// Only the explicitly enabled shell fixture owns these local dependencies.
/// No UserNotifications, production storage, or permission dialog is used.
@MainActor
final class AppShellUITestReminders: ObservableObject {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-personal-reminders")
    }

    let preferences: MovieNightReminderPreferenceStore
    let client: AppShellUITestReminderClient
    let reconciler: MovieNightReminderReconciler
    let permissions: NotificationsPermissionManager
    @Published private(set) var desiredCount = 0
    @Published private(set) var settingsOpenCount = 0
    @Published private(set) var isReady = false
    private weak var fixture: AppShellUITestFixture?
    private var preferenceObservation: AnyCancellable?

    var permissionRequests: Int { client.permissionRequests }

    init(fixture: AppShellUITestFixture) {
        self.fixture = fixture
        preferences = MovieNightReminderPreferenceStore(persistence: MovieNightReminderFilePersistence(
            rootURL: AppShellUITestConfiguration.rootURL,
            fileName: "reminder-ui-fixture-v1.json"))
        let client = AppShellUITestReminderClient()
        self.client = client
        if ProcessInfo.processInfo.arguments.contains("-reminder-permission-denied") {
            client.authorization = .denied
        } else if ProcessInfo.processInfo.arguments.contains("-reminder-permission-provisional") {
            client.authorization = .provisional
        } else if ProcessInfo.processInfo.arguments.contains("-reminder-permission-not-determined") {
            client.authorization = .notDetermined
        }
        client.failSettings = ProcessInfo.processInfo.arguments.contains("-reminder-permission-unreadable")
        reconciler = MovieNightReminderReconciler(client: client,
            now: { AppShellUITestClubData.now })
        permissions = NotificationsPermissionManager(settings: { try await client.settings() },
            requestAuthorization: {
                client.permissionRequests += 1
                client.authorization = .authorized
                return true
            })
        preferences.preferenceDidChange = { [weak self] in self?.requestReconcile() }
        preferenceObservation = preferences.$revision.dropFirst().sink { [weak self] _ in
            self?.refreshDesiredCount()
        }
    }

    var services: MovieNightReminderServices {
        MovieNightReminderServices(preferences: preferences, reconciler: reconciler,
            permissions: permissions, source: { [weak self] key in
                self?.source(key) ?? .unresolved(.notLoaded)
            }, requestReconcile: { [weak self] in self?.requestReconcile() },
            now: { AppShellUITestClubData.now },
            openSettings: { [weak self] in self?.settingsOpenCount += 1 })
    }

    func prepare() async {
        guard let fixture, !isReady else { return }
        await fixture.movieNightStore.initialLoadTask?.value
        _ = await fixture.groupStore.refresh()
        _ = await permissions.refreshSettings()
        requestReconcile()
        await reconciler.waitUntilIdle()
        refreshDesiredCount()
        isReady = true
    }

    func requestReconcile() {
        reconciler.request(prepare: { [weak self] count in
            guard let self else { return nil }
            let choices = try self.preferences.snapshot()
            let sources = Dictionary(uniqueKeysWithValues: choices.map { ($0.key, self.source($0.key)) })
            return try self.preferences.reconcileConfirmed(sources: sources,
                now: AppShellUITestClubData.now, nonOwnedPendingCount: count)
        })
    }

    private func source(_ key: MovieNightReminderKey) -> MovieNightReminderSource {
        guard let fixture, fixture.userStore.currentGroupId == key.groupID else {
            return .unresolved(.notLoaded)
        }
        return .project(key: key, events: fixture.movieNightStore.events(for: key.groupID),
            responses: fixture.movieNightStore.responsesByGroup[key.groupID] ?? [],
            memberIDs: Set(fixture.userStore.users.map(\.id)),
            groupName: fixture.movieStore.currentGroupName ?? key.groupID,
            memberName: fixture.userStore.users.first(where: { $0.id == key.memberID })?.name ?? "",
            read: .complete)
    }

    private func refreshDesiredCount() {
        desiredCount = (try? preferences.snapshot().filter {
            $0.leadTime != .off && $0.endReason == nil
        }.count) ?? -1
    }
}

@MainActor
final class AppShellUITestReminderClient: MovieNightNotificationClient {
    var authorization: MovieNightNotificationAuthorization = .authorized
    var failSettings = false
    var permissionRequests = 0
    private var pendingValues: [String: MovieNightNotificationPending] = [:]

    func settings() async throws -> MovieNightNotificationAuthorization {
        if failSettings { throw MovieNightNotificationClientError.unavailable }
        return authorization
    }

    func pending() async throws -> [MovieNightNotificationPending] { Array(pendingValues.values) }
    func delivered() async throws -> [MovieNightNotificationPending] { [] }
    func add(_ request: MovieNightReminderRequest) async throws {
        pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
    }
    func removePending(ids: [String]) async throws {
        for id in ids { pendingValues.removeValue(forKey: id) }
    }
    func removeDelivered(ids: [String]) async throws { }
}
#endif
