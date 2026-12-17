import XCTest

/// Common assertions for the native settings tab hosted by the isolated shell.
class AppShellSettingsUITestCase: AppShellUITestCase {
    @MainActor
    func openSyncDetails(in app: XCUIApplication, viaGroups: Bool = false,
                         file: StaticString = #filePath, line: UInt = #line) {
        let identifier = viaGroups ? "settings.discovery.details" : "settings.sync.details"
        let link = app.buttons[identifier]
        reveal(link, in: app)
        link.tap()
        XCTAssertTrue(app.navigationBars["iCloud & Gruppen"].waitForExistence(timeout: 5), file: file, line: line)
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app, file: file, line: line)
    }

    @MainActor
    func openDirectSettings(in app: XCUIApplication,
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(app.buttons["shell.global.settings"].exists, file: file, line: line)
        selectTab("Einstellungen", rawValue: "settings", in: app)
        assertSingleSettings(in: app, file: file, line: line)
    }

    @MainActor
    func assertSingleSettings(in app: XCUIApplication,
                              file: StaticString = #filePath, line: UInt = #line) {
        let settings = app.navigationBars.matching(identifier: "Einstellungen")
        XCTAssertTrue(settings.firstMatch.waitForExistence(timeout: 8), heldRatingEvidence(in: app),
                      file: file, line: line)
        XCTAssertEqual(settings.count, 1, file: file, line: line)
        waitLabel("shell.fixture.selectedTab", equals: "settings", in: app, file: file, line: line)
        XCTAssertFalse(settings.firstMatch.buttons["Schließen"].exists, file: file, line: line)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists, file: file, line: line)
    }

    @MainActor
    func leaveSettings(in app: XCUIApplication, returningTo rawValue: String = "club",
                       file: StaticString = #filePath, line: UInt = #line) {
        let titles = ["club": "Club", "movies": "Filme", "discover": "Entdecken", "stats": "Statistik"]
        guard let title = titles[rawValue] else {
            XCTFail("Unbekannter Rückkehr-Tab: \(rawValue)", file: file, line: line)
            return
        }
        selectTab(title, rawValue: rawValue, in: app)
    }
}
