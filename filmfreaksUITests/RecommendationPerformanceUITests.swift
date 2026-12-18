#if DEBUG && targetEnvironment(simulator)
import Foundation
import XCTest

/// Opt-in only. A regular test-plan run checks matrix construction without
/// launching a benchmark or inheriting the older shell measurement mode.
final class RecommendationPerformanceUITests: XCTestCase {
    @MainActor
    func testDiscoveryPerformance() throws {
        guard let mode = ProcessInfo.processInfo.environment["TMC_DISCOVERY_MODE"] else {
            let single = try DiscoveryMeasurementCase.matrix("quick")
            let full = try DiscoveryMeasurementCase.matrix("full")
            XCTAssertEqual(single.map(\.count), [100])
            XCTAssertEqual(single.map(\.iteration), [1])
            XCTAssertEqual(full.count, 15)
            XCTAssertEqual(Set(full.map(\.sessionID)).count, 15)
            for size in [100, 1_000, 5_000] {
                XCTAssertEqual(full.filter { $0.count == size }.map(\.iteration), [1, 2, 3, 4, 5])
            }
            XCTAssertThrowsError(try DiscoveryMeasurementCase.matrix(""))
            XCTAssertThrowsError(try DiscoveryMeasurementCase.matrix("shell"))
            return
        }
        for item in try DiscoveryMeasurementCase.matrix(mode) {
            let session = DiscoveryMeasurementDriver(item)
            defer {
                do { try session.cleanup() }
                catch { XCTFail("Isolierte Bereinigung fehlgeschlagen. \(error.localizedDescription)") }
            }
            try session.prepare()
            for cache in ["empty", "disk", "ram"] {
                let metrics = try session.measure(cache: cache)
                let sample = try DiscoveryMeasurementSample(item: item, cache: cache, readings: metrics)
                add(try sample.attachment())
                print("TMC-Discovery-Complete")
            }
        }
    }
}

struct DiscoveryMeasurementCase {
    let count: Int
    let iteration: Int
    let mode: String
    let sessionID = UUID().uuidString.lowercased()

    static func matrix(_ mode: String) throws -> [Self] {
        switch mode {
        case "quick": return [Self(count: 100, iteration: 1, mode: mode)]
        case "full":
            return (1..<6).flatMap { iteration in
                [100, 1_000, 5_000].map { Self(count: $0, iteration: iteration, mode: mode) }
            }
        default: throw ShellMeasurementError("Unbekannter Modus für Entdecken.")
        }
    }

    func arguments(_ phase: String) -> [String] {
        ["-app-shell-ui-test", "-tmc-discovery-measure", phase, "-tmc-size", String(count)]
    }
}
#endif
