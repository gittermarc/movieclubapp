import Foundation

/// Shared process boundary for app construction, service admission and persistence.
/// Launch ownership is captured once; only proof of a real test can close it later.
nonisolated enum DataSafetyRuntime {
    static let processID = UUID().uuidString.lowercased()
    private static let policy = DataSafetyRuntimePolicy(
        initialEvidence: .currentProcess(), processID: processID
    )
    private static let defaultsOwner = DataSafetyRuntimeDefaultsOwner()

    /// Called before SwiftUI wrappers, delegates and live stores are constructed.
    /// Kept explicit so hosted-test startup order is part of the app contract.
    @discardableResult
    static func prepareForAppBootstrap() -> DataSafetyRuntimeSnapshot {
        currentSnapshot
    }

    static var currentSnapshot: DataSafetyRuntimeSnapshot {
        policy.snapshot(considering: .currentProcess())
    }

    static var requiresIsolation: Bool { currentSnapshot.requiresIsolation }
    static var allowsLiveServices: Bool { currentSnapshot.allowsLiveServices }
    static var uiFixture: DataSafetyUIFixtureSelection? { currentSnapshot.uiFixture }

    /// Compatibility for callers that inject detector data; framework visibility
    /// is intentionally insufficient evidence of an active test process.
    static func requiresIsolation(
        environment: [String: String], arguments: [String], hasLoadedTestFramework: Bool
    ) -> Bool {
        DataSafetyRuntimeClassifier.decide(DataSafetyRuntimeEvidence(
            environment: environment, arguments: arguments,
            hasLoadedTestFramework: hasLoadedTestFramework
        )).requiresIsolation
    }

    static var processRoot: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("filmfreaks-isolated-processes", isDirectory: true)
            .appendingPathComponent(processID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        let snapshot = currentSnapshot
        guard let suiteName = snapshot.defaultsSuiteName else { return .standard }
        return defaultsOwner.defaults(suiteName: suiteName)
    }

    static func makeIsolatedRoot(component: String) -> URL {
        processRoot.appendingPathComponent("\(component)-\(UUID().uuidString)", isDirectory: true)
    }
}

/// A retained wrapper ensures AppStorage and helpers share the same suite owner.
/// This holder never opens productive defaults and creates no files itself.
private nonisolated final class DataSafetyRuntimeDefaultsOwner: @unchecked Sendable {
    private let lock = NSLock()
    private var suites: [String: UserDefaults] = [:]

    func defaults(suiteName: String) -> UserDefaults {
        lock.lock()
        defer { lock.unlock() }
        if let existing = suites[suiteName] { return existing }
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("Isolierte App-Einstellungen konnten nicht geöffnet werden.")
        }
        suites[suiteName] = defaults
        return defaults
    }
}

nonisolated enum DataSafetyIsolationError: LocalizedError, Sendable {
    case liveServiceDisabled

    var errorDescription: String? {
        "Live-Dienste sind in Tests und Previews deaktiviert. Grund: "
            + DataSafetyRuntime.currentSnapshot.effectiveDecision.diagnosticDescription
    }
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

    #if DEBUG
    /// The explicit UI fixture may retain only its own session across relaunch.
    /// No caller-supplied path or productive defaults can enter this initializer.
    init(appShellSessionID: String) {
        precondition(DataSafetyRuntime.uiFixture?.kind == .appShell
            && DataSafetyRuntime.uiFixture?.sessionID == appShellSessionID)
        guard let suite = DataSafetyRuntime.currentSnapshot.defaultsSuiteName else {
            preconditionFailure("UI fixtures require isolated defaults")
        }
        rootURL = AppShellUITestConfiguration.rootURL
        suiteName = suite
        defaults = DataSafetyRuntime.defaults
        persistence = PersistenceManager(baseDir: rootURL, userDefaults: defaults)
    }
    #endif

    func dispose() throws {
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
        defaults.removePersistentDomain(forName: suiteName)
        if FileManager.default.fileExists(atPath: rootURL.path) {
            try FileManager.default.removeItem(at: rootURL)
        }
    }
}
