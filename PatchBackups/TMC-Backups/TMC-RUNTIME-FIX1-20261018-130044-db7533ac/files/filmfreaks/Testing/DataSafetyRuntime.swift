import Foundation

/// Evaluated before the hosted test application's state or delegates are created.
/// This fallback protects forgotten dependencies; each fixture still owns separate resources.
nonisolated enum DataSafetyRuntime {
    static let processID = UUID().uuidString.lowercased()

    static var requiresIsolation: Bool {
        requiresIsolation(environment: ProcessInfo.processInfo.environment,
                          arguments: ProcessInfo.processInfo.arguments,
                          hasLoadedTestFramework: NSClassFromString("XCTestCase") != nil
                            || NSClassFromString("XCTest.XCTestCase") != nil
                            || Bundle.allBundles.contains { $0.bundleURL.pathExtension == "xctest" })
    }

    static func requiresIsolation(
        environment: [String: String], arguments: [String], hasLoadedTestFramework: Bool
    ) -> Bool {
        if hasLoadedTestFramework { return true }
        if environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" { return true }
        if environment["TMC_ISOLATED_TEST_HOST"] == "1" { return true }
        let testKeys = ["XCTestConfigurationFilePath", "XCTestBundlePath", "XCTestSessionIdentifier",
                        "SWIFT_TESTING_ENABLED", "SWIFT_TESTING_TEST_BUNDLE_PATH",
                        "XCInjectBundle", "XCInjectBundleInto"]
        if testKeys.contains(where: { environment[$0] != nil }) { return true }
        if environment["DYLD_INSERT_LIBRARIES"]?.localizedCaseInsensitiveContains("XCTestBundleInject") == true { return true }
        return arguments.contains { $0 == "-rating-draft-ui-test" || $0 == "-app-shell-ui-test" || $0 == "-tmc-isolated-test-host"
            || $0.hasSuffix(".xctest") || $0.contains("/xctest") }
    }

    static var allowsLiveServices: Bool { !requiresIsolation }

    static var processRoot: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("filmfreaks-isolated-processes", isDirectory: true)
            .appendingPathComponent(processID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        guard requiresIsolation else { return .standard }
        // The explicit UI fixture keeps its own session across app relaunches.
        // Shared helpers and AppStorage must use that same isolated suite.
        let isShellFixture = ProcessInfo.processInfo.arguments.contains("-app-shell-ui-test")
        let session = ProcessInfo.processInfo.environment[isShellFixture
            ? "TMC_APP_SHELL_UI_SESSION_ID" : "TMC_RATING_DRAFT_UI_SESSION_ID"]
        let uiSession = session.flatMap { UUID(uuidString: $0)?.uuidString.lowercased() }
        let suiteName: String
        if isShellFixture {
            suiteName = "filmfreaks.app-shell-ui-test.\(uiSession ?? processID)"
        } else if ProcessInfo.processInfo.arguments.contains("-rating-draft-ui-test"), let uiSession {
            suiteName = "filmfreaks.rating-draft-ui-test.\(uiSession)"
        } else {
            suiteName = "filmfreaks.isolated.process.\(processID)"
        }
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Isolierte App-Einstellungen konnten nicht geöffnet werden.")
        }
        return defaults
    }

    static func makeIsolatedRoot(component: String) -> URL {
        processRoot.appendingPathComponent("\(component)-\(UUID().uuidString)", isDirectory: true)
    }
}

nonisolated enum DataSafetyIsolationError: LocalizedError, Sendable {
    case liveServiceDisabled

    var errorDescription: String? { "Live-Dienste sind in Tests und Previews deaktiviert." }
}

/// A retained owner, rather than a global test singleton, gives concurrent fixtures
/// independent roots and preferences. Explicit dispose follows the fixture's flush.
@MainActor
final class DataSafetyResources {
    let rootURL: URL
    let defaults: UserDefaults
    let suiteName: String
    let persistence: PersistenceManager

    init(component: String = "fixture") {
        rootURL = DataSafetyRuntime.makeIsolatedRoot(component: component)
        suiteName = "filmfreaks.isolated.\(component).\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Isolierte Fixture-Einstellungen konnten nicht geöffnet werden.")
        }
        self.defaults = defaults
        persistence = PersistenceManager(baseDir: rootURL, userDefaults: defaults)
    }

    func dispose() throws {
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
        defaults.removePersistentDomain(forName: suiteName)
        if FileManager.default.fileExists(atPath: rootURL.path) {
            try FileManager.default.removeItem(at: rootURL)
        }
    }
}
