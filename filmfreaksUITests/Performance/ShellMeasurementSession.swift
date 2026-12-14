import Foundation
import XCTest

/// One isolated shell session and three separate app processes. No generated
/// files or defaults pass through the UI test runner's sandbox.
@MainActor
final class ShellMeasurementSession {
    let app = XCUIApplication()
    let configuration: ShellPerformanceCase

    init(_ configuration: ShellPerformanceCase) {
        self.configuration = configuration
        app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"] = configuration.sessionID
    }

    func prepare() throws {
        app.launchArguments = configuration.arguments("prepare")
        app.launch()
        try waitForPhase("prepared")
        app.terminate()
    }

    func launchUntilHittable() throws -> Double {
        app.launchArguments = configuration.arguments("run")
        let start = ProcessInfo.processInfo.systemUptime
        app.launch()
        try waitForPhase("club")
        let action = app.buttons["shell.club.plan-night"]
        guard action.waitForExistence(timeout: 60),
              action.wait(for: \.isHittable, toEqual: true, timeout: 60), action.isEnabled else {
            throw ShellMeasurementError("Im geladenen Club ist die Filmabendplanung nicht bedienbar.")
        }
        // Includes process launch, XCTest idleness checks and UI queries.
        return (ProcessInfo.processInfo.systemUptime - start) * 1_000
    }

    func finishOptionalWork() throws {
        try waitForPhase("stats")
        let state = app.staticTexts["stats.snapshot.state"]
        let availability = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == 'available'"), object: state)
        guard state.waitForExistence(timeout: 10),
              XCTWaiter.wait(for: [availability], timeout: 10) == .completed else {
            throw ShellMeasurementError("Die lokale Statistik fehlt bei angehaltenem Nachlauf.")
        }
        try tap("perf.finish")
        try waitForPhase("complete")
        guard state.exists, state.value as? String == "available" else {
            throw ShellMeasurementError("Der optionale Nachlauf hat die lokale Statistik verdrängt.")
        }
    }

    func collectAfterScroll() throws -> [String: Double] {
        try tap("perf.scroll.end")
        try waitForPhase("scrolled")
        let report = app.staticTexts["perf.metrics"]
        guard report.waitForExistence(timeout: 10) else {
            throw ShellMeasurementError("Der Messbericht der Shell fehlt.")
        }
        return try JSONDecoder().decode([String: Double].self, from: Data(report.label.utf8))
    }

    func cleanUp() throws {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = configuration.arguments("cleanup")
        app.launch()
        defer { app.terminate() }
        try waitForPhase("cleaned")
    }

    private func tap(_ id: String) throws {
        let button = app.buttons[id]
        guard button.waitForExistence(timeout: 10),
              button.wait(for: \.isHittable, toEqual: true, timeout: 10), button.isEnabled else {
            throw ShellMeasurementError("Messsteuerung nicht bedienbar: \(id)")
        }
        button.tap()
    }

    private func waitForPhase(_ expected: String) throws {
        let phase = app.staticTexts["perf.phase"]
        if phase.exists && phase.label == expected { return }
        let predicate = NSPredicate(format: "exists == true AND (label == %@ OR label == 'error')", expected)
        let ready = XCTNSPredicateExpectation(predicate: predicate, object: phase)
        let result = XCTWaiter.wait(for: [ready], timeout: 180)
        guard result == .completed, phase.exists, phase.label == expected else {
            let error = app.staticTexts["perf.error"]
            let actual = phase.exists ? phase.label : "fehlend"
            throw ShellMeasurementError("Erwartet \(expected), erhalten \(actual). "
                + (error.exists ? error.label : "Keine bestätigte Messgrenze."))
        }
    }
}
