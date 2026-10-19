import XCTest
import CoreGraphics

final class AppShellSettingsTabUITests: AppShellSettingsUITestCase {
    @MainActor
    func testBottomBarContainsExactlyFiveTabsWithSettingsAtTheRight() throws {
        let app = launchShell()
        let bar = app.tabBars.firstMatch
        try XCTSkipIf(!bar.exists || !bar.isHittable,
                      "Die iPad-Seitenleiste wird durch die adaptiven Navigationstests geprüft.")
        let titles = ["Club", "Filme", "Entdecken", "Statistik", "Einstellungen"]
        XCTAssertEqual(bar.buttons.count, 5)
        var previousX: CGFloat = -1
        for title in titles {
            let button = bar.buttons[title]
            XCTAssertTrue(button.exists)
            XCTAssertTrue(button.isHittable)
            XCTAssertGreaterThan(button.frame.midX, previousX)
            previousX = button.frame.midX
        }
        openDirectSettings(in: app)
        XCTAssertFalse(app.buttons["shell.global.settings.menu"].exists)
        XCTAssertTrue(app.searchFields["Einstellungen durchsuchen"].exists)
    }

    @MainActor
    func testSettingsSearchAndSubpageSurviveTabChangesAndGroupSwitchReturnsToSettingsRoot() {
        let app = launchShell()
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        openDirectSettings(in: app)
        let search = app.searchFields["Einstellungen durchsuchen"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Schrift\n")
        let display = app.buttons["settings.display"]
        XCTAssertTrue(display.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["settings.streaming.providers"].exists)
        selectTab("Club", rawValue: "club", in: app)
        openDirectSettings(in: app)
        XCTAssertEqual(search.value as? String, "Schrift")
        display.tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        selectTab("Einstellungen", rawValue: "settings", in: app)
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "0", in: app)
        assertSingleSettings(in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    @MainActor
    func testUnknownSearchShowsHelpfulEmptyStateAndCanBeCleared() {
        let app = launchShell()
        openDirectSettings(in: app)
        let search = app.searchFields["Einstellungen durchsuchen"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("zzzzq")
        XCTAssertTrue(app.staticTexts["Keine Einstellung gefunden"].waitForExistence(timeout: 5))
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        XCTAssertTrue(app.staticTexts["settings.sync.group"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Keine Einstellung gefunden"].exists)
    }
}
