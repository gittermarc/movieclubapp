import XCTest

@MainActor
extension ThemeJourneyUITests {
    func openAppearance(in app: XCUIApplication) {
        selectTab("Einstellungen", rawValue: "settings", in: app)
        let entry = app.buttons["settings.display"]
        XCTAssertTrue(entry.wait(for: \.isHittable, toEqual: true, timeout: 8))
        entry.tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
    }

    func choose(_ cinema: Cinema, in app: XCUIApplication) {
        let list = app.descendants(matching: .any).matching(identifier: "appearance.list").firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        let strip = app.scrollViews["appearance.presets"]
        revealInViewport(strip, name: "PR12-Presets", scroll: list, in: app, attempts: 8)
        let id = "appearance.preset." + cinema.rawValue
        let refreshes = app.staticTexts["shell.fixture.refreshCount"]
        XCTAssertTrue(refreshes.waitForExistence(timeout: 5))
        let before = refreshes.label
        tapFixtureButton(id, strip: "appearance.presets", in: app)
        waitLabel("shell.fixture.theme.resolved", equals: cinema.palette, in: app)
        let selected = strip.buttons[id]
        XCTAssertTrue(selected.wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertEqual(selected.value as? String, "Ausgewählt")
        XCTAssertTrue(selected.label.contains(cinema.title))
        XCTAssertTrue(selected.isHittable)
        record(.appearance, cinema, in: app)

        // Read the real preview, including its independent rating mode.
        let preview = app.staticTexts["appearance.preview.ratingMode"]
        revealInViewport(preview, name: "PR12-Vorschau", scroll: list, in: app, attempts: 10)
        XCTAssertTrue(preview.label.contains("Beispielwerte"))
        XCTAssertTrue(preview.label.contains("Bewertung"))
        XCTAssertEqual(refreshes.label, before)
    }

    func returnToAppearance(_ cinema: Cinema, in app: XCUIApplication) {
        visit("Einstellungen", tab: "settings", cinema: cinema, in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
        let list = app.descendants(matching: .any).matching(identifier: "appearance.list").firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        let strip = app.scrollViews["appearance.presets"]
        revealInViewport(strip, name: "PR12-Rückkehr", scroll: list, in: app, attempts: 10,
                         initiallyForward: false)
        XCTAssertTrue(strip.buttons["appearance.preset." + cinema.rawValue].isSelected)
    }
}
