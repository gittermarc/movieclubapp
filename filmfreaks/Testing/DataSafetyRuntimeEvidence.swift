import Foundation

/// Only an actually loaded executable test bundle is evidence. Framework names,
/// resource-bundle names and unrelated arguments containing “xctest” are not.
nonisolated struct DataSafetyLoadedBundleEvidence: Equatable, Sendable {
    let bundleURL: URL
    let executableURL: URL?
    let isLoaded: Bool
    let packageType: String?
    let executableName: String?

    var isExecutableTestBundle: Bool {
        guard isLoaded, packageType == "BNDL", bundleURL.isFileURL,
              bundleURL.pathExtension.lowercased() == "xctest",
              let executableURL, executableURL.isFileURL, let executableName,
              !executableName.isEmpty, executableName != ".", executableName != "..",
              !executableName.contains("/"), !executableName.contains("\\") else { return false }
        let executable = executableURL.standardizedFileURL
        let bundle = bundleURL.standardizedFileURL
        return executable == bundle.appendingPathComponent(executableName).standardizedFileURL
            || executable == bundle.appendingPathComponent("Contents/MacOS")
                .appendingPathComponent(executableName).standardizedFileURL
    }
}

nonisolated struct DataSafetyRuntimeEvidence: Equatable, Sendable {
    var environment: [String: String]
    var arguments: [String]
    /// Captured only to make passive framework scenarios explicit in pure tests.
    /// This value never grants evidence of an active test.
    var hasLoadedTestFramework: Bool
    var loadedBundles: [DataSafetyLoadedBundleEvidence]

    init(environment: [String: String] = [:], arguments: [String] = [],
         hasLoadedTestFramework: Bool = false, loadedBundles: [DataSafetyLoadedBundleEvidence] = []) {
        self.environment = environment
        self.arguments = arguments
        self.hasLoadedTestFramework = hasLoadedTestFramework
        self.loadedBundles = loadedBundles
    }

    static func currentProcess() -> DataSafetyRuntimeEvidence {
        DataSafetyRuntimeEvidence(
            environment: ProcessInfo.processInfo.environment,
            arguments: ProcessInfo.processInfo.arguments,
            loadedBundles: Bundle.allBundles.filter { $0.bundleURL.pathExtension.lowercased() == "xctest" }.map { bundle in
                DataSafetyLoadedBundleEvidence(
                    bundleURL: bundle.bundleURL,
                    executableURL: bundle.executableURL,
                    isLoaded: bundle.isLoaded,
                    packageType: bundle.object(forInfoDictionaryKey: "CFBundlePackageType") as? String,
                    executableName: bundle.object(forInfoDictionaryKey: "CFBundleExecutable") as? String
                )
            }
        )
    }
}

nonisolated enum DataSafetyRuntimeClassifier {
    static func decide(_ evidence: DataSafetyRuntimeEvidence) -> DataSafetyRuntimeDecision {
        let environment = evidence.environment
        let arguments = evidence.arguments
        if arguments.contains("-rating-draft-ui-test") { return testing(.ratingDraftFixture) }
        if arguments.contains("-app-shell-ui-test") { return testing(.appShellFixture) }
        if arguments.contains("-tmc-isolated-test-host") || isEnabled(environment["TMC_ISOLATED_TEST_HOST"]) {
            return testing(.explicitTestHost)
        }
        if isEnabled(environment["XCODE_RUNNING_FOR_PREVIEWS"]) {
            return DataSafetyRuntimeDecision(mode: .preview, reason: .previewLaunch)
        }
        if isPath(environment["XCTestConfigurationFilePath"], pathExtension: "xctestconfiguration") {
            return testing(.xctestConfiguration)
        }
        if let session = environment["XCTestSessionIdentifier"], UUID(uuidString: session) != nil {
            return testing(.xctestSession)
        }
        if isPath(environment["XCTestBundlePath"], pathExtension: "xctest")
            || isPath(environment["XCInjectBundle"], pathExtension: "xctest") {
            return testing(.xctestBundleLaunch)
        }
        if isEnabled(environment["SWIFT_TESTING_ENABLED"]) { return testing(.swiftTestingEnabled) }
        if isTestBundleLocation(environment["SWIFT_TESTING_TEST_BUNDLE_PATH"]) {
            return testing(.swiftTestingBundle)
        }
        if let libraries = environment["DYLD_INSERT_LIBRARIES"], libraries.split(separator: ":").contains(where: {
            (String($0) as NSString).lastPathComponent == "libXCTestBundleInject.dylib"
        }) {
            return testing(.xctestInjection)
        }
        if let executable = arguments.first, executable.hasPrefix("/"),
           (executable as NSString).lastPathComponent == "xctest",
           arguments.dropFirst().contains(where: { isTestBundleLocation($0) }) {
            return testing(.xctestRunner)
        }
        if evidence.loadedBundles.contains(where: \.isExecutableTestBundle) { return testing(.loadedTestBundle) }
        return DataSafetyRuntimeDecision(mode: .application, reason: .normalApplication)
    }

    private static func testing(_ reason: DataSafetyRuntimeReason) -> DataSafetyRuntimeDecision {
        DataSafetyRuntimeDecision(mode: .testing, reason: reason)
    }

    private static func isEnabled(_ value: String?) -> Bool {
        guard let value else { return false }
        return ["1", "true", "yes", "on"].contains(value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }

    private static func isPath(_ value: String?, pathExtension expectedExtension: String) -> Bool {
        guard let value, value.hasPrefix("/"), !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        return (value as NSString).pathExtension.lowercased() == expectedExtension
    }

    /// Swift Testing can receive the test bundle or its executable. Accept its
    /// canonical bundle layout, rather than a substring anywhere in a path.
    private static func isTestBundleLocation(_ value: String?) -> Bool {
        guard let value, value.hasPrefix("/") else { return false }
        let url = URL(fileURLWithPath: value).standardizedFileURL
        if url.pathExtension.lowercased() == "xctest" { return true }
        let parent = url.deletingLastPathComponent()
        let bundle: URL
        if parent.pathExtension.lowercased() == "xctest" {
            bundle = parent
        } else if parent.lastPathComponent == "MacOS",
                  parent.deletingLastPathComponent().lastPathComponent == "Contents" {
            bundle = parent.deletingLastPathComponent().deletingLastPathComponent()
        } else {
            return false
        }
        return bundle.pathExtension.lowercased() == "xctest"
            && url.lastPathComponent == bundle.deletingPathExtension().lastPathComponent
    }
}
