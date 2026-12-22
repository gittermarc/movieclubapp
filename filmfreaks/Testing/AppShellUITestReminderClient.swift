#if DEBUG
import Foundation
import UserNotifications

/// Models only the local notification center. The last accepted envelope
/// survives removal from the pending list so an in-flight response can arrive
/// on launch. Only the real reconciler writes a delivery receipt.
@MainActor
final class AppShellUITestReminderClient: MovieNightNotificationClient {
    var authorization: MovieNightNotificationAuthorization = .authorized
    private(set) var permissionRequests = 0
    private(set) var writeAttempts = 0
    private let failSettings: Bool
    private let storage: MovieNightReminderFilePersistence
    private let clock: @MainActor () -> Date
    private var firedAt: Date?
    private(set) lazy var permissions = NotificationsPermissionManager(settings: { [weak self] in
        guard let self, !self.failSettings else { throw MovieNightNotificationClientError.unavailable }
        return self.authorization
    }, requestAuthorization: { [weak self] in
        guard let self else { throw MovieNightNotificationClientError.unavailable }
        self.permissionRequests += 1
        self.authorization = .authorized
        return true
    })

    init(root: URL, now: @escaping @MainActor () -> Date) {
        clock = now
        storage = MovieNightReminderFilePersistence(rootURL: root, fileName: "reminder-ui-system-v1.json")
        let arguments = ProcessInfo.processInfo.arguments
        failSettings = arguments.contains("-reminder-permission-unreadable")
        if arguments.contains("-reminder-permission-denied") {
            authorization = .denied
        } else if arguments.contains("-reminder-permission-provisional") {
            authorization = .provisional
        } else if arguments.contains("-reminder-permission-not-determined") {
            authorization = .notDetermined
        }
        firedAt = try? read().firedAt
    }

    var lastAccepted: MovieNightReminderRequest? { try? read().lastAccepted?.request }
    var now: Date { max(clock(), firedAt ?? .distantPast) }

    /// Keep time monotonic across relaunch. Re-adding the same request after
    /// clock rollback could otherwise mask a missing original receipt.
    func advanceToFireDate(of request: MovieNightReminderRequest) throws {
        var state = try read()
        guard state.lastAccepted?.request == request else { throw MovieNightNotificationClientError.invalidRequest }
        state.firedAt = max(now, request.fireDate)
        try save(state)
        firedAt = state.firedAt
    }

    func settings() async throws -> MovieNightNotificationAuthorization {
        try await permissions.readAuthorization()
    }

    func pending() async throws -> [MovieNightNotificationPending] {
        try read().notifications.filter { $0.fireDate > now }.map(\.item)
    }

    func delivered() async throws -> [MovieNightNotificationPending] {
        try read().notifications.filter { $0.fireDate <= now }.map(\.item)
    }

    func add(_ request: MovieNightReminderRequest) async throws {
        let system = try MovieNightNotificationCodec.encode(request, now: now)
        guard MovieNightNotificationCodec.decode(system).request == request else {
            throw MovieNightNotificationClientError.invalidRequest
        }
        var state = try read()
        let accepted = Envelope(payload: request.payload, fireDate: request.fireDate, message: request.message)
        state.notifications.removeAll { $0.request.id == request.id }
        state.notifications.append(accepted)
        state.lastAccepted = accepted
        try save(state)
    }

    func removePending(ids: [String]) async throws {
        var state = try read()
        state.notifications.removeAll { $0.fireDate > now && ids.contains($0.request.id) }
        try save(state)
    }

    func removeDelivered(ids: [String]) async throws {
        var state = try read()
        state.notifications.removeAll { $0.fireDate <= now && ids.contains($0.request.id) }
        try save(state)
    }

    private func read() throws -> State {
        guard let data = try storage.load() else { return State() }
        let state = try JSONDecoder().decode(State.self, from: data)
        try state.lastAccepted?.payload.validate()
        for item in state.notifications { try item.payload.validate() }
        return state
    }

    private func save(_ state: State) throws {
        writeAttempts += 1
        let data = try JSONEncoder().encode(state)
        try storage.save(data)
        guard try storage.load() == data else { throw MovieNightReminderPersistenceError.verificationFailed }
    }

    private nonisolated struct State: Codable {
        var notifications: [Envelope] = []
        var lastAccepted: Envelope?
        var firedAt: Date?
    }

    private nonisolated struct Envelope: Codable {
        let payload: MovieNightReminderPayload
        let fireDate: Date
        let message: MovieNightReminderMessage

        var request: MovieNightReminderRequest {
            MovieNightReminderRequest(payload: payload, fireDate: fireDate, message: message)
        }

        var item: MovieNightNotificationPending {
            MovieNightNotificationPending(id: request.id, request: request)
        }
    }
}
#endif
