import Foundation
import Testing
@testable import filmfreaks

/// Different injected process IDs exercise the comparison logic. Only a
/// separate app launch can establish durability of Foundation preferences.
@MainActor
struct DefaultsLaunchProbeTests {
    private typealias Probe = DefaultsLaunchProbe

    @Test func comparesThePreviousReceiptAndRotatesOnlyOncePerProcess() throws {
        let files = DataSafetyResources(component: "probe-relaunch")
        defer { try? files.dispose() }
        let marker = files.rootURL.appendingPathComponent(Probe.fileName)
        let first = check(files, "A")
        #expect(first == .firstLaunch)
        let bytes = try Data(contentsOf: marker)
        let token = try #require(files.defaults.string(forKey: Probe.key))
        #expect(UUID(uuidString: token) != nil)
        let repeated = check(files, "A")
        #expect(repeated == .sameProcess)
        let unchanged = try Data(contentsOf: marker)
        #expect(unchanged == bytes)
        #expect(files.defaults.string(forKey: Probe.key) == token)

        let next = check(files, "B")
        #expect(next == .confirmed)
        let rotated = try #require(files.defaults.string(forKey: Probe.key))
        #expect(rotated != token)
    }

    @Test(arguments: [false, true])
    func missingOrStaleTokenIsReportedAndRecoveryIsPossible(stale: Bool) {
        let files = DataSafetyResources(component: "probe-missing")
        defer { try? files.dispose() }
        let first = check(files, "A")
        #expect(first == .firstLaunch)
        if stale {
            files.defaults.set(UUID().uuidString, forKey: Probe.key)
        } else {
            files.defaults.removeObject(forKey: Probe.key)
        }
        let missing = check(files, "B")
        let recovered = check(files, "C")
        #expect(missing == .mismatch)
        #expect(recovered == .confirmed)
    }

    @Test func aMatchingValueInAnotherSuiteCannotConfirmTheSpecifiedDomain() {
        let files = DataSafetyResources(component: "probe-exact")
        let other = DataSafetyResources(component: "probe-empty")
        defer { try? files.dispose(); try? other.dispose() }
        let first = check(files, "A")
        #expect(first == .firstLaunch)
        let status = Probe.check(root: files.rootURL, defaults: files.defaults,
                                 domain: other.suiteName, processID: "B")
        #expect(status == .mismatch)
        #expect(other.defaults.object(forKey: Probe.key) == nil)
    }

    @Test(arguments: [false, true])
    func brokenAndFutureMarkersRemainUntouched(future: Bool) throws {
        let files = DataSafetyResources(component: "probe-invalid")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(Probe.fileName)
        let futureBytes = try JSONSerialization.data(withJSONObject: [
            "version": 2, "token": UUID().uuidString, "processID": "A"
        ])
        let original = future ? futureBytes : Data("invalid".utf8)
        try original.write(to: url, options: .atomic)
        files.defaults.set("untouched", forKey: Probe.key)
        let status = check(files, "B")
        let reloaded = try Data(contentsOf: url)
        #expect(status == .fileError)
        #expect(reloaded == original)
        #expect(files.defaults.string(forKey: Probe.key) == "untouched")
    }

    @Test func blockedFileLeavesDefaultsAlone() throws {
        let files = DataSafetyResources(component: "probe-failure")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent(Probe.fileName)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        let status = check(files, "A")
        #expect(status == .fileError)
        #expect(files.defaults.object(forKey: Probe.key) == nil)
    }

    private func check(_ files: DataSafetyResources, _ process: String) -> Probe.Status {
        Probe.check(root: files.rootURL, defaults: files.defaults, domain: files.suiteName, processID: process)
    }
}
