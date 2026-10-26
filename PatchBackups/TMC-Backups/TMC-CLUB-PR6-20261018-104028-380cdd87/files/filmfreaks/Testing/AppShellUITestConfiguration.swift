#if DEBUG
import Foundation

/// Explicit opt-in; ordinary Debug launches never construct these dependencies.
@MainActor
enum AppShellUITestConfiguration {
    static var isEnabled: Bool { contains("-app-shell-ui-test") }
    static var holdsReadiness: Bool { contains("-shell-ui-hold-ready") }
    static var startsWithQuickstart: Bool { contains("-shell-ui-quickstart") }
    static var queuesEarlyPush: Bool { contains("-shell-ui-early-push") }
    static var usesClubHomeData: Bool { contains("-club-home-ui-test") }
    static var clubScenario: String {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-club-home-scenario"),
              arguments.indices.contains(index + 1) else { return "full" }
        return arguments[index + 1]
    }

    private static func contains(_ value: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(value)
    }

    static let sessionID: String = {
        let supplied = ProcessInfo.processInfo.environment["TMC_APP_SHELL_UI_SESSION_ID"] ?? ""
        return UUID(uuidString: supplied)?.uuidString.lowercased() ?? DataSafetyRuntime.processID
    }()

    static var rootURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AppShellUITests", isDirectory: true)
            .appendingPathComponent(sessionID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        guard let value = UserDefaults(suiteName: "filmfreaks.app-shell-ui-test.\(sessionID)") else {
            preconditionFailure("Isolierte Shell-Einstellungen konnten nicht geöffnet werden.")
        }
        return value
    }
}
#endif
