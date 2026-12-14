import Foundation
import XCTest

/// Default: three repetitions with 100 movies for each initial app-cache state.
/// The dedicated runner explicitly selects the full Debug matrix.
final class ShellPerformanceUITests: AppShellUITestCase {
    @MainActor
    func testCollectionPerformance() throws {
        let mode = try ShellPerformanceMode.selected()
        for configuration in mode.matrix {
            try withCollection(configuration) { session, route, launchMS in
                let start = ProcessInfo.processInfo.systemUptime
                route.run()
                let duration = ProcessInfo.processInfo.systemUptime - start
                var report = try session.collectAfterScroll()
                report["launchToHittableMS"] = launchMS
                report["scrollMS"] = duration * 1_000
                report["scrollGestures"] = Double(route.gestureCount)
                report["scrollWidthPoints"] = Double(route.viewportSize.width)
                report["scrollHeightPoints"] = Double(route.viewportSize.height)
                let sample = try ShellPerformanceSample(configuration: configuration, report: report)
                add(try sample.attachment())
                // Progress only. The runner validates retained JSON and XCTest results separately.
                print("TMC-Sample-Complete")
            }
        }
    }

    @MainActor
    func testCollectionScrollMetrics() throws {
        let mode = try ShellPerformanceMode.selected()
        // A separate steady-process route. XCTest owns its repetitions and
        // memory metric. Neither contributes an extra launch to the matrix.
        try withCollection(mode.scrollCase) { session, route, _ in
            let options = XCTMeasureOptions()
            options.iterationCount = mode.repetitions
            measure(metrics: [XCTClockMetric(), XCTMemoryMetric(application: session.app)], options: options) {
                route.run()
            }
            _ = try session.collectAfterScroll()
        }
    }

    @MainActor
    private func withCollection(
        _ configuration: ShellPerformanceCase,
        perform: @MainActor (ShellMeasurementSession, ShellScrollRoute, Double) throws -> Void
    ) throws {
        let session = ShellMeasurementSession(configuration)
        defer {
            do { try session.cleanUp() }
            catch { XCTFail("Isolierte Bereinigung fehlgeschlagen: \(error.localizedDescription)") }
        }
        try session.prepare()
        let launchMS = try session.launchUntilHittable()
        waitLabel("shell.fixture.selectedTab", equals: "club", in: session.app)
        selectTab("Statistik", rawValue: "stats", in: session.app)
        try session.finishOptionalWork()
        selectTab("Filme", rawValue: "movies", in: session.app)
        let route = try ShellScrollRoute(in: session.app)
        try perform(session, route, launchMS)
    }
}
