import XCTest

/// Common assertions for the real SettingsView hosted by the isolated shell.
class AppShellSettingsUITestCase: AppShellUITestCase {
    @MainActor
    func openDirectSettings(in app: XCUIApplication,
                            file: StaticString = #filePath, line: UInt = #line) {
        let buttons = app.buttons.matching(identifier: "shell.global.settings")
        let button = buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertEqual(buttons.count, 1, file: file, line: line)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        XCTAssertEqual(button.label, "Einstellungen", file: file, line: line)
        XCTAssertGreaterThanOrEqual(button.frame.width, 44, file: file, line: line)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44, file: file, line: line)
        for identifier in ["shell.global.search", "shell.global.menu"] {
            let actions = app.buttons.matching(identifier: identifier)
            XCTAssertTrue(actions.firstMatch.waitForExistence(timeout: 5), file: file, line: line)
            let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"),
                                                     object: actions.firstMatch)
            XCTAssertEqual(XCTWaiter.wait(for: [hittable], timeout: 5), .completed, file: file, line: line)
            XCTAssertEqual(actions.count, 1, file: file, line: line)
            XCTAssertTrue(actions.firstMatch.isHittable, file: file, line: line)
        }
        button.tap()
        assertSingleSettings(in: app, file: file, line: line)
    }

    @MainActor
    func assertSingleSettings(in app: XCUIApplication,
                              file: StaticString = #filePath, line: UInt = #line) {
        let settings = app.navigationBars.matching(identifier: "Einstellungen")
        XCTAssertTrue(settings.firstMatch.waitForExistence(timeout: 8), file: file, line: line)
        XCTAssertEqual(settings.count, 1, file: file, line: line)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists, file: file, line: line)
    }

    @MainActor
    func closeSettings(in app: XCUIApplication,
                       file: StaticString = #filePath, line: UInt = #line) {
        let close = app.navigationBars["Einstellungen"].buttons["Schließen"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), file: file, line: line)
        close.tap()
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForNonExistence(timeout: 8), file: file, line: line)
    }
}
