import Combine
import Foundation
@testable import filmfreaks

@MainActor
final class ReminderUIAdmission: MovieNightReminderAdmission {
    let key: MovieNightReminderKey
    let source: MovieNightCalendarSource
    @Published private(set) var retired = false
    var isCurrent: Bool { !retired }
    var retirement: AnyPublisher<Bool, Never> { $retired.eraseToAnyPublisher() }

    init(_ fixture: ReminderStorageFixture) throws {
        key = fixture.key
        source = try MovieNightCalendarSource(event: fixture.event, groupName: "Club")
    }

    func invalidate() { retired = true }
}

@MainActor
final class ReminderUIFixture {
    let values: ReminderStorageFixture
    let admission: ReminderUIAdmission
    let persistence = ReminderStoragePersistence()
    let preferences: MovieNightReminderPreferenceStore
    let client: MovieNightReminderSystemFake
    let reconciler: MovieNightReminderReconciler
    let permissions: NotificationsPermissionManager
    var source: MovieNightReminderSource
    private(set) var reconcileRequests = 0

    init() throws {
        let values = try ReminderStorageFixture()
        self.values = values
        admission = try ReminderUIAdmission(values)
        source = values.source
        preferences = MovieNightReminderPreferenceStore(persistence: persistence)
        let client = MovieNightReminderSystemFake()
        self.client = client
        reconciler = MovieNightReminderReconciler(client: client, now: { values.now })
        permissions = NotificationsPermissionManager(settings: { try await client.settings() },
            requestAuthorization: { client.authorization = .authorized; return true })
        preferences.preferenceDidChange = { [weak self] in self?.requestReconcile() }
    }

    var services: MovieNightReminderServices {
        MovieNightReminderServices(preferences: preferences, reconciler: reconciler,
            permissions: permissions, source: { [weak self] _ in self?.source ?? .unresolved(.notLoaded) },
            requestReconcile: { [weak self] in self?.requestReconcile() }, now: { [values] in values.now })
    }

    func requestReconcile() {
        reconcileRequests += 1
        reconciler.request(prepare: { [weak self] count in
            guard let self else { return nil }
            return try self.preferences.reconcileConfirmed(sources: [self.values.key: self.source],
                now: self.values.now, nonOwnedPendingCount: count)
        })
    }
}
