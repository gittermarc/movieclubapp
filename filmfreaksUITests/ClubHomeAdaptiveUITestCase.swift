import Foundation
import XCTest
import UIKit

class ClubHomeAdaptiveUITestCase: ClubHomeUITestCase {
    @MainActor
    func launchAdaptiveClub(scenario: String = "full", arguments: [String] = []) -> XCUIApplication {
        launchClub(scenario: scenario, arguments: ["-club-home-layout-probes"] + arguments)
    }

    @MainActor
    func launchWideAdaptiveClub(arguments: [String] = []) throws -> XCUIApplication {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchAdaptiveClub(arguments: arguments)
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900,
                      "Benötigt ein iPad-Fenster ab 900 Punkten; schmale Fenster werden separat geprüft.")
        let content = try sample("dashboard", in: app)
        XCTAssertLessThanOrEqual(content.width, 1_041)
        try XCTSkipIf(content.width < 720,
                      "Das tatsächliche Club-Inhaltsfenster bietet weniger als 720 Punkte.")
        waitForColumns(true, in: app)
        return app
    }

    @MainActor
    func waitForColumns(_ enabled: Bool, section: String = "personal", in app: XCUIApplication) {
        let element = app.staticTexts["shell.club.layout.\(section)"]
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", enabled ? "column" : "stack"),
                                                 object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 8), .completed)
    }

    @MainActor
    func sample(_ section: String, in app: XCUIApplication) throws -> ClubHomeLayoutSample {
        let element = app.staticTexts["shell.club.layout.\(section)"]
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        return try XCTUnwrap(ClubHomeLayoutSample(label: element.label))
    }

    @MainActor
    func slotIdentities(in app: XCUIApplication) throws -> [String] {
        try ["night", "personal", "activity", "year"].map { try sample($0, in: app).instance }
    }
}

struct ClubHomeLayoutSample {
    let instance: String
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    init?(label: String) {
        let parts = label.split(separator: "|")
        guard parts.count == 5, UUID(uuidString: String(parts[0])) != nil,
              let x = Double(parts[1]), let y = Double(parts[2]),
              let width = Double(parts[3]), let height = Double(parts[4]),
              x.isFinite, y.isFinite, width.isFinite, height.isFinite, width > 0, height > 0 else { return nil }
        self.instance = String(parts[0])
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}
