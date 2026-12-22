import XCTest

extension ClubHomeThemeUITests {
    @MainActor
    func cinemaArguments(style: String, artwork: String) -> [String] {
        ["-club-home-display", style, "-club-home-artwork", artwork, "-shell-ui-scroll-viewport"]
    }

    @MainActor
    func launchCinema(scenario: String = "full", style: String = "redCarpet",
                      artwork: String = "success", extra: [String] = []) -> XCUIApplication {
        let app = launchAdaptiveClub(scenario: scenario,
            arguments: cinemaArguments(style: style, artwork: artwork) + extra)
        verifyTheme(style, in: app)
        return app
    }

    @MainActor
    func verifyTheme(_ style: String, tab: String = "club", in app: XCUIApplication) {
        waitLabel("shell.fixture.theme.active", equals: style, in: app)
        let effective = style == "driveIn" ? "driveIn-light" : "redCarpet-dark"
        waitLabel("shell.fixture.theme.resolved", equals: effective, in: app)
        waitLabel("shell.fixture.selectedTab", equals: tab, in: app)
    }

    @MainActor
    func switchTo(_ style: String, tab: String = "club", in app: XCUIApplication) {
        let control = app.buttons["shell.fixture.theme.switch"]
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        XCTAssertTrue(control.isHittable)
        control.tap()
        verifyTheme(style, tab: tab, in: app)
    }

    @MainActor
    func sampleState(_ expected: String, in app: XCUIApplication) {
        app.buttons["shell.fixture.theme.sample"].tap()
        waitLabel("shell.fixture.theme.comparison", equals: expected, in: app)
    }

    @MainActor
    func verifyNight(in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
        waitLabel("shell.fixture.theme.event", equals: nextNightID, in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
    }

    @MainActor
    func checkSingleHeader(in app: XCUIApplication) {
        let headers = app.descendants(matching: .any).matching(identifier: "shell.header")
        XCTAssertTrue(headers.firstMatch.waitForExistence(timeout: 8))
        XCTAssertEqual(headers.count, 1)
        for role in ["group", "member", "activity"] {
            let item = app.buttons["content.context.\(role)"]
            XCTAssertTrue(item.waitForExistence(timeout: 5))
            XCTAssertTrue(item.isHittable)
            XCTAssertGreaterThanOrEqual(item.frame.width, 44)
            XCTAssertGreaterThanOrEqual(item.frame.height, 44)
        }
    }

    @MainActor
    func saveComparison(_ style: String, scene: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-Themes-PR04-\(style)-\(scene)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
