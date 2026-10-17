#if DEBUG
import Foundation

/// A dedicated launch opt-in. Normal Debug and all Release launches use the real app.
@MainActor
enum RatingDraftUITestConfiguration {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-draft-ui-test")
    }

    static var simulatesLocalFailure: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-ui-local-failure")
    }

    static var simulatesPendingSync: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-ui-pending-sync")
    }

    static let sessionID: String = {
        let supplied = ProcessInfo.processInfo.environment["TMC_RATING_DRAFT_UI_SESSION_ID"] ?? ""
        return UUID(uuidString: supplied)?.uuidString.lowercased() ?? "missing-session"
    }()

    static var rootURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RatingDraftUITests", isDirectory: true)
            .appendingPathComponent(sessionID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: "filmfreaks.rating-draft-ui-test.\(sessionID)") else {
            preconditionFailure("Isolierte Entwurfstest-Einstellungen konnten nicht geöffnet werden.")
        }
        return defaults
    }
}
#endif
