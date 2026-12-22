import XCTest

final class DisplaySettingsRelaunchUITests: AppShellSettingsUITestCase {
    @MainActor
    func testRedCarpetSurvivesRelaunch() {
        verifyPresetRelaunch("redCarpet", title: "Red Carpet", subtitle: "Samtrot und Gold zur Premiere",
                             tags: ["Dunkel", "Cozy", "Cards"], accessible: false)
    }

    @MainActor
    func testDriveInReopensSelectedAtLargeTypeAndHighContrast() {
        verifyPresetRelaunch("driveIn", title: "Drive-In", subtitle: "Sommerabend im Autokino",
                             tags: ["Hell", "Normal", "Plain"], accessible: true)
    }

    @MainActor
    func testHiddenMovieYearSurvivesRelaunchWithStalePreferences() {
        let app = launchShell(arguments: ["-shell-ui-display-persistence"])
        let year = openYearSwitch(in: app, phase: "Jahr-Start")
        XCTAssertEqual(year.value as? String, "1")
        year.tap()
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == '0'"), object: year)
        let result = XCTWaiter.wait(for: [hidden], timeout: 5)
        if result != .completed { viewportEvidence("Jahr-Umschalten", in: app) }
        XCTAssertEqual(result, .completed)

        // Keep the session ID and its files, but supply the old preference on the next launch.
        app.terminate()
        app.launchArguments.append("-shell-ui-stale-year")
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        let restored = openYearSwitch(in: app, phase: "Jahr-Neustart")
        XCTAssertEqual(restored.value as? String, "0")
    }

    @MainActor
    func testIsolatedPreferencesReturnThePreviousProcessMarker() {
        let app = launchShell(arguments: ["-shell-ui-display-persistence"])
        openDisplay(in: app)
        XCTAssertTrue(app.staticTexts["appearance.launchProbe.firstLaunch"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        openDisplay(in: app)
        XCTAssertTrue(app.staticTexts["appearance.launchProbe.confirmed"].waitForExistence(timeout: 5),
                      "Der eigene Prüfwert der isolierten Testsuite fehlt nach dem App-Neustart. Speicherstatus in der Darstellung prüfen.")
    }

    @MainActor
    func openDisplay(in app: XCUIApplication) {
        openDirectSettings(in: app)
        let display = app.buttons["settings.display"]
        reveal(display, in: app)
        display.tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func openYearSwitch(in app: XCUIApplication, phase: String) -> XCUIElement {
        openDisplay(in: app)
        return revealYearSwitch(in: app, phase: phase)
    }
}
