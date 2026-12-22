import XCTest

final class SettingsThemeUITests: AppShellSettingsUITestCase {
    @MainActor
    func testDisplayStorageFailurePreservesTheCurrentChoice() {
        let app = launchShell(arguments: ["-shell-ui-settings-theme", "driveIn", "-shell-ui-settings-locked"])
        openDirectSettings(in: app)
        let display = app.buttons["settings.display"]
        reveal(display, in: app)
        display.tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
        let error = app.descendants(matching: .any).matching(identifier: "appearance.storageError").firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        XCTAssertTrue(error.label.contains("Darstellungsdatei"))
        let retry = app.buttons["appearance.storageRetry"]
        reveal(retry, in: app)
        retry.tap()
        XCTAssertTrue(error.exists)
        capture("Speicherfehler-driveIn", in: app)
        let list = app.descendants(matching: .any).matching(identifier: "appearance.list").firstMatch
        let strip = app.scrollViews["appearance.presets"]
        _ = revealInViewport(strip, name: "Darstellung-Presets", scroll: list, in: app, attempts: 8)
        let current = strip.buttons["appearance.preset.driveIn"]
        XCTAssertTrue(current.wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertEqual(current.value as? String, "Ausgewählt")
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
    }

    @MainActor
    func testBothCinemaThemesKeepSettingsSearchAndRecoveryReachable() {
        for theme in ["redCarpet", "driveIn"] {
            let app = launchShell(arguments: ["-shell-ui-settings-theme", theme, "-shell-ui-settings-errors"])
            XCTAssertEqual(app.staticTexts["shell.fixture.ready"].value as? String, theme)
            openDirectSettings(in: app)
            XCTAssertTrue(app.buttons["settings.display"].waitForExistence(timeout: 5))
            capture("Einstellungen-" + theme, in: app)
            let search = app.searchFields["Einstellungen durchsuchen"]
            search.tap()
            search.typeText("zzzzq")
            XCTAssertTrue(app.staticTexts["Keine Einstellung gefunden"].waitForExistence(timeout: 5))
            search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
            search.typeText("Wiederherstellung\n")
            let recovery = app.buttons["settings.recovery"]
            reveal(recovery, in: app)
            recovery.tap()
            XCTAssertTrue(app.navigationBars["Sammlung wiederherstellen"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["movie-cache-recovery-read"].waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["movie-cache-recovery-apply"].exists)
            waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
            app.terminate()
        }
    }

    @MainActor
    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-THEMES-PR11-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
