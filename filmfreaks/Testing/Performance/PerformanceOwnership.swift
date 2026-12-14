#if DEBUG
import Foundation

/// Never adopt an existing unmarked shell session. A failed setup may still
/// clean up the exact root it claimed, without walking other test sessions.
@MainActor
struct PerformanceOwnership {
    private nonisolated struct Receipt: Codable, Equatable {
        let owner: String
        let session: String
        let version: Int
        let count: Int
        let disk: Bool
        let fails: Bool
    }

    private let root: URL
    private let receipt: Receipt
    private let files = FileManager.default
    private var marker: URL { root.appendingPathComponent("tmc-benchmark-owner.json") }
    private var claim: URL { root.appendingPathComponent("measurement-started") }

    init(root: URL, request: PerformanceRequest) throws {
        guard root.lastPathComponent == request.sessionID,
              root.deletingLastPathComponent().lastPathComponent == "AppShellUITests" else {
            throw PerformanceRequest.Failure.ownership
        }
        self.root = root
        receipt = Receipt(owner: "filmfreaks.shell.performance", session: request.sessionID,
                          version: PerformanceCollection.version, count: request.count,
                          disk: request.disk, fails: request.fails)
    }

    func create() throws {
        let parent = root.deletingLastPathComponent()
        try files.createDirectory(at: parent, withIntermediateDirectories: true)
        try requireKind(parent, .typeDirectory)
        guard !files.fileExists(atPath: root.path) else { throw PerformanceRequest.Failure.ownership }
        try files.createDirectory(at: root, withIntermediateDirectories: false)
        try JSONEncoder().encode(receipt).write(to: marker, options: .withoutOverwriting)
        try verify()
    }

    func verify() throws {
        try requireKind(root.deletingLastPathComponent(), .typeDirectory)
        try requireKind(root, .typeDirectory)
        try requireKind(marker, .typeRegular)
        guard try JSONDecoder().decode(Receipt.self, from: Data(contentsOf: marker)) == receipt else {
            throw PerformanceRequest.Failure.ownership
        }
    }

    func startOnce() throws {
        try verify()
        guard !files.fileExists(atPath: claim.path) else { throw PerformanceRequest.Failure.alreadyRun }
        try Data([1]).write(to: claim, options: .withoutOverwriting)
    }

    private func requireKind(_ url: URL, _ expected: FileAttributeType) throws {
        let values = try files.attributesOfItem(atPath: url.path)
        guard values[.type] as? FileAttributeType == expected else {
            throw PerformanceRequest.Failure.ownership
        }
    }
}
#endif
