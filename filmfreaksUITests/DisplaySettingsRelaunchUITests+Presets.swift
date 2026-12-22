import CoreGraphics
import XCTest

extension DisplaySettingsRelaunchUITests {
    @MainActor
    func verifyPresetRelaunch(_ raw: String, title: String, subtitle: String, tags: [String],
                              accessible: Bool) {
        var arguments = ["-shell-ui-display-persistence"]
        if accessible { arguments.append("-shell-ui-display-accessible") }
        let app = launchShell(arguments: arguments)
        let session = app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"]
        XCTAssertNotNil(session)
        let id = "appearance.preset.\(raw)"

        openDisplay(in: app)
        let strip = presetStrip(in: app)
        // The helper measures the horizontal viewport after revealing the row vertically.
        tapFixtureButton(id, strip: "appearance.presets", in: app)
        assertSelected(id, in: strip, app: app, title: title, subtitle: subtitle, tags: tags)
        let surface = raw == "redCarpet" ? "redCarpet-dark" : "driveIn-light"
        waitLabel("shell.fixture.theme.resolved", equals: surface, in: app)

        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        XCTAssertTrue(session == app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"])
        waitLabel("shell.fixture.theme.resolved", equals: surface, in: app)
        openDisplay(in: app)
        // No tap, horizontal gesture or preset-specific launch argument after the restart.
        let restored = presetStrip(in: app)
        assertSelected(id, in: restored, app: app, title: title, subtitle: subtitle, tags: tags)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-THEMES-PR12-\(raw)-Neustart"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func appearanceList(in app: XCUIApplication) -> XCUIElement {
        let list = app.descendants(matching: .any).matching(identifier: "appearance.list").firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        return list
    }

    @MainActor
    func presetStrip(in app: XCUIApplication, forward: Bool = true) -> XCUIElement {
        let list = appearanceList(in: app)
        let strip = app.scrollViews["appearance.presets"]
        return revealInViewport(strip, name: "Darstellung-Presets", scroll: list, in: app,
                                attempts: 20, initiallyForward: forward)
    }

    @MainActor
    private func assertSelected(_ id: String, in strip: XCUIElement, app: XCUIApplication,
                                title: String, subtitle: String, tags: [String]) {
        let card = strip.buttons[id]
        XCTAssertTrue(card.waitForExistence(timeout: 5), id)
        XCTAssertTrue(card.wait(for: \.isSelected, toEqual: true, timeout: 5), id)
        XCTAssertEqual(card.value as? String, "Ausgewählt")
        XCTAssertEqual(card.label, ([title, subtitle] + tags).joined(separator: ". "))
        let visible = strip.frame.intersection(app.windows.firstMatch.frame)
        guard card.frame.midX >= visible.minX, card.frame.midX <= visible.maxX else {
            viewportEvidence("Darstellung-Preset-horizontal", in: app)
            XCTFail("Die aktive Karte \(id) muss beim Öffnen horizontal sichtbar sein.")
            return
        }
        // Cards can differ in height at accessibility sizes. Only move the outer list vertically.
        revealInViewport(card, name: "Darstellung-\(id)", scroll: appearanceList(in: app),
                         in: app, attempts: 5)
        let frame = card.frame
        XCTAssertGreaterThanOrEqual(frame.width, 44)
        XCTAssertGreaterThanOrEqual(frame.height, 44)
        XCTAssertTrue(strip.frame.contains(CGPoint(x: frame.midX, y: frame.midY)),
                      "Die aktive Karte muss beim Öffnen im sichtbaren Bereich liegen.")
    }
}
