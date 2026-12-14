#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceSessionTests {
    private let id = UUID().uuidString.lowercased()

    private func request(_ extra: [String] = [], cache: String = "empty") throws -> PerformanceRequest {
        try PerformanceRequest(arguments: ["-app-shell-ui-test", "-tmc-performance", "run",
            "-tmc-size", "100", "-tmc-cache", cache, "-tmc-optional", "success"] + extra,
            sessionID: id, sizes: PerformanceCollection.sizes)
    }

    private func session(_ resources: DataSafetyResources) -> URL {
        resources.rootURL.appendingPathComponent("AppShellUITests").appendingPathComponent(id)
    }

    @Test func rejectsInvalidOrCompetingArguments() {
        #expect(throws: PerformanceRequest.Failure.self) { try request(["-tmc-size", "5000"]) }
        #expect(throws: PerformanceRequest.Failure.self) { try request(["-shell-ui-quickstart"]) }
        #expect(throws: PerformanceRequest.Failure.self) { try request(cache: "ram") }
    }

    @Test func refusesUnmarkedDirectoryWithoutTouchingIt() throws {
        let resources = DataSafetyResources(component: "performance-unmarked")
        defer { try? resources.dispose() }
        let root = session(resources)
        let files = FileManager.default
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let existing = root.appendingPathComponent("existing")
        try Data([42]).write(to: existing)
        let owner = try PerformanceOwnership(root: root, request: request())
        #expect(throws: PerformanceRequest.Failure.self) { try owner.create() }
        #expect(throws: (any Error).self) { try owner.verify() }
        let contents = try files.contentsOfDirectory(atPath: root.path)
        let data = try Data(contentsOf: existing)
        #expect(contents == ["existing"])
        #expect(data == Data([42]))
    }

    @Test func newProcessMustMatchReceiptAndCannotMeasureTwice() throws {
        let resources = DataSafetyResources(component: "performance-once")
        defer { try? resources.dispose() }
        let root = session(resources)
        let initial = try PerformanceOwnership(root: root, request: request())
        try initial.create()
        let mismatch = try PerformanceOwnership(root: root, request: request(cache: "disk"))
        #expect(throws: PerformanceRequest.Failure.self) { try mismatch.verify() }
        let next = try PerformanceOwnership(root: root, request: request())
        try next.startOnce()
        #expect(throws: PerformanceRequest.Failure.self) { try initial.startOnce() }
        try next.verify()

        let marker = root.appendingPathComponent("tmc-benchmark-owner.json")
        let moved = root.appendingPathComponent("moved")
        let files = FileManager.default
        try files.moveItem(at: marker, to: moved)
        try files.createSymbolicLink(at: marker, withDestinationURL: moved)
        #expect(throws: PerformanceRequest.Failure.self) { try next.verify() }
    }
}
#endif
