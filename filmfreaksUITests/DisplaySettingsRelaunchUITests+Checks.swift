import XCTest

@MainActor
extension DisplaySettingsRelaunchUITests {
    func chooseDesign(_ raw: String, title: String, in app: XCUIApplication, forward: Bool = true) {
        let strip = presetStrip(in: app, forward: forward)
        let id = "appearance.preset." + raw
        tapFixtureButton(id, strip: "appearance.presets", in: app)
        let card = strip.buttons[id]
        XCTAssertTrue(card.wait(for: \.isSelected, toEqual: true, timeout: 5), id)
        XCTAssertTrue(card.label.hasPrefix(title + ". "), id)
        XCTAssertEqual(card.value as? String, "Ausgewählt")
        expectDesign(title, in: app, forward: true)
    }

    func expectDesign(_ title: String, in app: XCUIApplication, forward: Bool) {
        let list = appearanceList(in: app)
        let status = list.descendants(matching: .any).matching(identifier: "appearance.preset.active").firstMatch
        revealInViewport(status, name: "Darstellung-Auswahl", scroll: list, in: app, attempts: 24,
                         initiallyForward: forward)
        XCTAssertEqual(status.label, "Aktives Preset")
        expectValue(status, value: title)
    }

    func expectSwitch(_ control: XCUIElement, value: String) {
        XCTAssertEqual(control.elementType, .switch)
        expectValue(control, value: value)
    }

    private func expectValue(_ control: XCUIElement, value: String) {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value),
                                              object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: 5), .completed, control.identifier)
    }

    func expectStandard(in app: XCUIApplication) {
        let style = app.staticTexts["shell.fixture.theme.resolved"]
        let system = NSPredicate(format: "label IN %@", ["standard-dark", "standard-light"])
        let ready = XCTNSPredicateExpectation(predicate: system, object: style)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 5), .completed)
    }

    func expectPreview(_ mode: String, in app: XCUIApplication) {
        let note = app.staticTexts["appearance.preview.ratingMode"]
        revealInViewport(note, name: "Darstellung-Vorschau", scroll: appearanceList(in: app),
                         in: app, attempts: 12)
        waitLabel("appearance.preview.ratingMode", equals: "Beispielwerte für den Durchschnitt „\(mode)“.", in: app)
    }

    func selectFazit(in app: XCUIApplication) {
        let list = appearanceList(in: app)
        let picker = list.descendants(matching: .any).matching(identifier: "appearance.ratingDisplayMode").firstMatch
        revealInViewport(picker, name: "Darstellung-Maßstab", scroll: list, in: app, attempts: 24)
        let segment = list.segmentedControls.buttons["Fazit"].firstMatch
        if segment.exists {
            segment.tap()
        } else {
            // Accessibility sizes use the native menu instead of a segmented picker.
            picker.tap()
            let choice = app.buttons["Fazit"].firstMatch
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            choice.tap()
        }
        let help = list.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",
                                                        "Zeigt den Durchschnitt der Fazit-Wertung")).firstMatch
        revealInViewport(help, name: "Darstellung-Fazit", scroll: list, in: app, attempts: 6)
    }
}
