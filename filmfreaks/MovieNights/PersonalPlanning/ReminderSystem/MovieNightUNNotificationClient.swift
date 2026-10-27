import Foundation
import UserNotifications

/// All mutations are called exclusively by the process reconciler. No center,
/// delegate, permission prompt, directory or registration is created at init.
@MainActor
final class MovieNightUNNotificationClient: MovieNightNotificationClient {
    private let permissions: NotificationsPermissionManager
    private let now: @MainActor () -> Date

    init(permissions: NotificationsPermissionManager? = nil,
         now: @escaping @MainActor () -> Date = Date.init) {
        self.permissions = permissions ?? .shared
        self.now = now
    }

    func settings() async throws -> MovieNightNotificationAuthorization {
        try requireLiveAccess()
        return try await permissions.readAuthorization()
    }

    func pending() async throws -> [MovieNightNotificationPending] {
        try requireLiveAccess()
        let values = await UNUserNotificationCenter.current().pendingNotificationRequests()
        try requireLiveAccess()
        return values.map(MovieNightNotificationCodec.decode)
    }

    func delivered() async throws -> [MovieNightNotificationPending] {
        try requireLiveAccess()
        let values = await UNUserNotificationCenter.current().deliveredNotifications()
        try requireLiveAccess()
        return values.map { MovieNightNotificationCodec.decode($0.request) }
    }

    func add(_ request: MovieNightReminderRequest) async throws {
        try requireLiveAccess()
        let value = try MovieNightNotificationCodec.encode(request, now: now())
        try await UNUserNotificationCenter.current().add(value)
    }

    func removePending(ids: [String]) async throws {
        try requireLiveAccess()
        let owned = ids.filter(MovieNightReminderNamespace.owns)
        guard !owned.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: owned)
        // Removal itself has a Void API. The subsequent serialized center read
        // is the fence; a call returning is never a successful removal proof.
        let actual = await center.pendingNotificationRequests()
        try requireLiveAccess()
        let removedIDs = Set(owned)
        guard !actual.contains(where: { removedIDs.contains($0.identifier) }) else {
            throw MovieNightNotificationClientError.removalUnconfirmed
        }
    }

    func removeDelivered(ids: [String]) async throws {
        try requireLiveAccess()
        let owned = ids.filter(MovieNightReminderNamespace.owns)
        guard !owned.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: owned)
        let actual = await center.deliveredNotifications()
        try requireLiveAccess()
        let removedIDs = Set(owned)
        guard !actual.contains(where: { removedIDs.contains($0.request.identifier) }) else {
            throw MovieNightNotificationClientError.removalUnconfirmed
        }
    }

    private func requireLiveAccess() throws {
        guard DataSafetyRuntime.allowsLiveServices else { throw MovieNightNotificationClientError.unavailable }
    }
}
