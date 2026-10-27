import Foundation

nonisolated enum MovieNightNotificationAuthorization: Equatable, Sendable {
    case authorized, provisional, denied, notDetermined, ephemeral

    var permitsScheduling: Bool {
        switch self {
        case .authorized, .provisional, .ephemeral: return true
        case .denied, .notDetermined: return false
        }
    }
}

/// Unknown requests retain their identifier for accounting; they never acquire
/// a personal payload merely because they share a prefix.
nonisolated struct MovieNightNotificationPending: Equatable, Sendable {
    let id: String
    let request: MovieNightReminderRequest?
}

@MainActor
protocol MovieNightNotificationClient: AnyObject {
    func settings() async throws -> MovieNightNotificationAuthorization
    func pending() async throws -> [MovieNightNotificationPending]
    func delivered() async throws -> [MovieNightNotificationPending]
    func add(_ request: MovieNightReminderRequest) async throws
    func removePending(ids: [String]) async throws
    func removeDelivered(ids: [String]) async throws
}

nonisolated enum MovieNightNotificationClientError: Error, LocalizedError, Equatable, Sendable {
    case unavailable, invalidRequest, removalUnconfirmed

    var errorDescription: String? {
        switch self {
        case .unavailable: return "Systemmitteilungen sind in diesem Betriebsmodus nicht verfügbar."
        case .invalidRequest: return "Der Erinnerungsauftrag enthält keinen gültigen zukünftigen Zeitpunkt."
        case .removalUnconfirmed: return "Die gezielte Entfernung beim System ist noch nicht bestätigt."
        }
    }
}
