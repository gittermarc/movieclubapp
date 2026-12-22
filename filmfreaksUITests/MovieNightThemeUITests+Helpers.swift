import XCTest

extension MovieNightThemeUITests {
    @MainActor
    func launchNightPlanning(_ style: String, arguments: [String]) -> XCUIApplication {
        let app = launchShell(arguments: [
            "-shell-ui-planning", "-shell-ui-calendar-viewport", "-shell-ui-night-theme", style
        ] + arguments)
        expectNightTheme(style, in: app)
        return app
    }

    @MainActor
    func exposePlanning(_ control: XCUIElement, section: String, forward: Bool = true, in app: XCUIApplication) {
        let scroll = app.scrollViews["movieNight.\(section).scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        let picker = app.descendants(matching: .any).matching(identifier: "movieNight.planning.section").firstMatch
        revealInViewport(control, name: "PR06-\(section)", scroll: scroll, in: app,
                         attempts: 40, inset: picker, initiallyForward: forward)
        XCTAssertTrue(control.isHittable)
    }

    @MainActor
    func expectNightTheme(_ style: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.theme.resolved",
                  equals: style == "redCarpet" ? "redCarpet-dark" : "driveIn-light", in: app)
    }

    func otherNightTheme(_ style: String) -> String {
        style == "redCarpet" ? "driveIn" : "redCarpet"
    }

    @MainActor
    func switchNightTheme(from style: String, in app: XCUIApplication) {
        let change = app.buttons["shell.fixture.night.theme"]
        XCTAssertTrue(change.isHittable)
        change.tap()
        waitLabel("shell.fixture.night.evidence", equals: "baseline", in: app)
        expectNightTheme(otherNightTheme(style), in: app)
        let compare = app.buttons["shell.fixture.night.compare"]
        XCTAssertTrue(compare.isHittable)
        compare.tap()
        waitLabel("shell.fixture.night.evidence", equals: "unchanged", in: app)
    }

    @MainActor
    func captureNight(_ style: String, _ scene: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-Themes-PR06-\(style)-\(scene)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
