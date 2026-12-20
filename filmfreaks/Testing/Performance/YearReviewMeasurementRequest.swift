#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Only explicitly selected simulator sessions can create, consume and
/// dispose of these files. All paths originate in the existing isolated root.
@MainActor
struct YearReviewMeasurementRequest {
    typealias Phase = YearReviewMeasurementCommand.Phase
    typealias Failure = PerformanceRequest.Failure
    private let command: YearReviewMeasurementCommand
    let suite: String
    let root: URL
    private let files = FileManager.default
    var phase: Phase { command.phase }
    var count: Int { command.count }
    var session: String { command.session }
    var runID: String { command.runID }
    var simulatorID: String { command.simulatorID }
    private var parent: URL { root.deletingLastPathComponent() }
    private var owner: URL { root.appendingPathComponent("year-review-owner") }
    private var ready: URL { root.appendingPathComponent("year-review-ready") }
    private var started: URL { root.appendingPathComponent("year-review-started") }

    init() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        let process = ProcessInfo.processInfo
        guard runtime.requiresIsolation, !runtime.allowsLiveServices,
              let fixture = runtime.uiFixture, fixture.kind == .appShell,
              let suite = runtime.defaultsSuiteName, suite == fixture.suiteName,
              let id = process.environment["TMC_APP_SHELL_UI_SESSION_ID"], fixture.sessionID == id,
              let simulator = process.environment["SIMULATOR_UDID"],
              PerformanceCollection.version == 1 else { throw Failure.arguments }
        command = try YearReviewMeasurementCommand(arguments: process.arguments, session: id,
                                                   simulatorID: simulator, sizes: PerformanceCollection.sizes)
        self.suite = suite
        root = AppShellUITestConfiguration.rootURL
        guard root.lastPathComponent == id, parent.lastPathComponent == "AppShellUITests"
        else { throw Failure.ownership }
    }

    func prepare() throws {
        guard phase == .prepare, !files.fileExists(atPath: root.path),
              AppShellUITestConfiguration.defaults.persistentDomain(forName: suite)?.isEmpty != false
        else { throw Failure.ownership }
        try files.createDirectory(at: parent, withIntermediateDirectories: true)
        try requireKind(parent, .typeDirectory)
        try files.createDirectory(at: root, withIntermediateDirectories: false)
        try command.receipt.write(to: owner, options: .withoutOverwriting)
        try verify()
        let resources = DataSafetyResources(appShellSessionID: session)
        try PerformanceCollection.prepare(count: count, groupID: AppShellUITestFixture.groupA, resources: resources)
        try PerformanceDefaultsCheck(sessionID: session).prepare(resources: resources)
        try verify()
        try command.receipt.write(to: ready, options: .withoutOverwriting)
    }

    func claim() throws {
        guard phase == .measure else { throw Failure.configuration }
        try verify()
        try requireReceipt(ready)
        try PerformanceDefaultsCheck(sessionID: session).verify(defaults: AppShellUITestConfiguration.defaults,
                                                                suite: suite)
        guard !files.fileExists(atPath: started.path) else { throw Failure.alreadyRun }
        try command.receipt.write(to: started, options: .withoutOverwriting)
    }

    func cleanup() throws {
        guard phase == .cleanup else { throw Failure.configuration }
        try verify()
        let resources = DataSafetyResources(appShellSessionID: session)
        try verify()
        try resources.dispose()
    }

    private func verify() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        guard runtime.requiresIsolation, !runtime.allowsLiveServices,
              runtime.uiFixture?.kind == .appShell, runtime.uiFixture?.sessionID == session,
              runtime.defaultsSuiteName == suite else { throw Failure.ownership }
        try requireKind(parent, .typeDirectory)
        try requireKind(root, .typeDirectory)
        try requireReceipt(owner)
    }

    private func requireReceipt(_ file: URL) throws {
        try requireKind(file, .typeRegular)
        guard try Data(contentsOf: file) == command.receipt else { throw Failure.ownership }
    }

    private func requireKind(_ url: URL, _ kind: FileAttributeType) throws {
        let attributes = try files.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == kind else { throw Failure.ownership }
    }
}
#endif
