#if DEBUG && targetEnvironment(simulator)
import Foundation

/// A separate receipt and one-shot claims prevent adoption of a shell
/// benchmark, a UI fixture or a previous attempt by the same runner.
@MainActor
struct DiscoveryMeasurementRequest {
    enum Phase: String { case prepare, empty, disk, cleanup }
    typealias Failure = PerformanceRequest.Failure
    let phase: Phase
    let count: Int
    let session: String
    let suite: String
    let root: URL
    private let files = FileManager.default
    private var parent: URL { root.deletingLastPathComponent() }
    private var owner: URL { root.appendingPathComponent("discovery-owner") }
    private var responses: URL { root.appendingPathComponent("discovery-responses.json") }
    var cache: URL { root.appendingPathComponent("DiscoveryCache", isDirectory: true) }
    private var receipt: Data {
        Data("discovery/\(session)/\(count)/\(PerformanceCollection.version)/\(DiscoveryMeasurementPages.version)".utf8)
    }

    init() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        let args = ProcessInfo.processInfo.arguments
        func value(_ option: String) throws -> String {
            let hits = args.indices.filter { args[$0] == option }
            guard hits.count == 1, let first = hits.first, args.indices.contains(first + 1)
            else { throw Failure.arguments }
            return args[first + 1]
        }
        let conflicts = ["-tmc-performance", "-shell-ui-", "-club-", "-planning-", "-abschluss-", "-rating-draft-"]
        guard runtime.requiresIsolation, !runtime.allowsLiveServices,
              let fixture = runtime.uiFixture, fixture.kind == .appShell,
              let suite = runtime.defaultsSuiteName, suite == fixture.suiteName,
              let id = ProcessInfo.processInfo.environment["TMC_APP_SHELL_UI_SESSION_ID"],
              UUID(uuidString: id)?.uuidString.lowercased() == id, fixture.sessionID == id,
              args.contains("-app-shell-ui-test"),
              !args.contains(where: { argument in conflicts.contains { argument.hasPrefix($0) } }),
              let phase = Phase(rawValue: try value("-tmc-discovery-measure")),
              let count = Int(try value("-tmc-size")), PerformanceCollection.sizes.contains(count),
              PerformanceCollection.version == 1 else { throw Failure.arguments }
        self.phase = phase
        self.session = id
        self.suite = suite
        self.count = count
        self.root = AppShellUITestConfiguration.rootURL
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
        try receipt.write(to: owner, options: .withoutOverwriting)
        try verify()
        let resources = DataSafetyResources(appShellSessionID: session)
        let group = AppShellUITestFixture.groupA
        try PerformanceCollection.prepare(count: count, groupID: group, resources: resources)
        resources.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        try PerformanceDefaultsCheck(sessionID: session).prepare(resources: resources)
        let pages = try DiscoveryMeasurementPages.prepare(count: count)
        try JSONEncoder().encode(pages).write(to: responses, options: .withoutOverwriting)
        guard try readPages() == pages else { throw Failure.configuration }
        try verify()
    }

    func claim() throws -> DiscoveryMeasurementPages {
        try verify()
        let defaults = AppShellUITestConfiguration.defaults
        try PerformanceDefaultsCheck(sessionID: session).verify(defaults: defaults, suite: suite)
        guard defaults.string(forKey: WatchProvidersRegionSettings.storageKey) == "DE"
        else { throw Failure.configuration }
        let empty = root.appendingPathComponent("empty-started")
        switch phase {
        case .empty:
            guard !files.fileExists(atPath: cache.path) else { throw Failure.alreadyRun }
            try receipt.write(to: empty, options: .withoutOverwriting)
        case .disk:
            try requireKind(cache, .typeDirectory)
            try requireKind(empty, .typeRegular)
            guard try Data(contentsOf: empty) == receipt else { throw Failure.ownership }
            try receipt.write(to: root.appendingPathComponent("disk-started"), options: .withoutOverwriting)
        default:
            throw Failure.configuration
        }
        return try readPages()
    }

    func cleanup() throws {
        guard phase == .cleanup else { throw Failure.configuration }
        try verify()
        let resources = DataSafetyResources(appShellSessionID: session)
        try verify()
        try resources.dispose()
    }

    private func readPages() throws -> DiscoveryMeasurementPages {
        try requireKind(responses, .typeRegular)
        let pages = try JSONDecoder().decode(DiscoveryMeasurementPages.self, from: Data(contentsOf: responses))
        try pages.validate(count: count)
        return pages
    }

    private func verify() throws {
        try requireKind(parent, .typeDirectory)
        try requireKind(root, .typeDirectory)
        try requireKind(owner, .typeRegular)
        guard try Data(contentsOf: owner) == receipt else { throw Failure.ownership }
    }

    private func requireKind(_ url: URL, _ kind: FileAttributeType) throws {
        let attributes = try files.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == kind else { throw Failure.ownership }
    }
}
#endif
