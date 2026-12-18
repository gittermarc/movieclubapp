#if DEBUG && targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
final class DiscoveryMeasurementDriver {
    private let app = XCUIApplication()
    private let item: DiscoveryMeasurementCase
    private var firstID: String?

    init(_ item: DiscoveryMeasurementCase) {
        self.item = item
        app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"] = item.sessionID
    }

    func prepare() throws {
        app.launchArguments = item.arguments("prepare")
        app.launch()
        try waitForPhase("prepared")
        app.terminate()
    }

    func cleanup() throws {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = item.arguments("cleanup")
        app.launch()
        defer { app.terminate() }
        try waitForPhase("cleaned")
    }

    func measure(cache: String) throws -> [String: Double] {
        switch cache {
        case "empty", "disk":
            if app.state != .notRunning { app.terminate() }
            app.launchArguments = item.arguments(cache)
            app.launch()
        case "ram":
            guard app.state == .runningForeground else { throw error("Die Disk-Sitzung wurde beendet.") }
            try action("leave").tap()
        default: throw error("Unbekannter Cachezustand.")
        }
        try waitForPhase("ready")
        let open = try action("open")
        let predicate = NSPredicate(format: "identifier BEGINSWITH 'discover.movie.' AND identifier ENDSWITH '.details'")
        let first = app.buttons.matching(predicate).firstMatch
        guard !first.exists else { throw error("Vor dem Öffnen ist bereits eine Karte sichtbar.") }

        // Includes XCTest interaction and idleness, SwiftUI rendering and
        // accessibility queries. No process launch or subsequent detail tap.
        let start = ProcessInfo.processInfo.systemUptime
        open.tap()
        guard first.waitForExistence(timeout: 60),
              first.wait(for: \.isHittable, toEqual: true, timeout: 60), first.isEnabled else {
            throw error("Die erste Empfehlung ist nicht bedienbar.")
        }
        let elapsed = (ProcessInfo.processInfo.systemUptime - start) * 1_000

        let id = first.identifier
        guard firstID == nil || firstID == id else { throw error("Die unveränderte Reihe hat gewechselt.") }
        firstID = id
        let window = app.windows.firstMatch
        guard window.exists else { throw error("Die Fenstermaße fehlen.") }
        let size = window.frame.size
        first.tap()
        try waitForPhase("complete")
        let report = app.staticTexts["discovery.measure.metrics"]
        guard report.waitForExistence(timeout: 10) else { throw error("Der Messbericht fehlt.") }
        var values = try JSONDecoder().decode([String: Double].self, from: Data(report.label.utf8))
        values["windowWidth"] = Double(size.width)
        values["windowHeight"] = Double(size.height)
        values["hittableMS"] = elapsed
        return values
    }

    private func action(_ name: String) throws -> XCUIElement {
        let button = app.buttons["discovery.measure." + name]
        guard button.waitForExistence(timeout: 10),
              button.wait(for: \.isHittable, toEqual: true, timeout: 10), button.isEnabled else {
            throw error("Messsteuerung \(name) ist nicht bedienbar.")
        }
        return button
    }

    private func waitForPhase(_ expected: String) throws {
        let phase = app.staticTexts["discovery.measure.phase"]
        if phase.exists && phase.label == expected { return }
        let predicate = NSPredicate(format: "exists == true AND (label == %@ OR label == 'error')", expected)
        let ready = XCTNSPredicateExpectation(predicate: predicate, object: phase)
        guard XCTWaiter.wait(for: [ready], timeout: 180) == .completed,
              phase.exists, phase.label == expected else {
            throw error("Messphase \(expected) wurde nicht erreicht.")
        }
    }

    private func error(_ detail: String) -> ShellMeasurementError {
        let problem = app.staticTexts["discovery.measure.error"]
        let label = problem.exists ? problem.label : ""
        return ShellMeasurementError("\(item.count) Filme · Lauf \(item.iteration) · \(detail) \(label)")
    }
}
#endif
