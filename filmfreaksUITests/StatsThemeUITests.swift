import XCTest

final class StatsThemeUITests: AppShellUITestCase {
    @MainActor
    func testStyleChangeKeepsFilterAndOpensTimelineDetail() {
        let app = launchStatistics(theme: "redCarpet")
        let period = app.buttons["stats.range.all"]
        XCTAssertEqual(period.value as? String, "Ausgewählt")
        let location = app.buttons["stats.filter.location"].label
        capture("Statistik", theme: "redCarpet", in: app)
        changeTheme(to: "driveIn", in: app)
        XCTAssertEqual(period.value as? String, "Ausgewählt")
        XCTAssertEqual(app.buttons["stats.filter.location"].label, location)
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["8.0"].firstMatch.exists)
        capture("Statistik", theme: "driveIn", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.selectedPeople"].label, "80")

        // A real range change starts a second request. The second theme change
        // must keep this non-default filter and the in-flight request.
        let recent = app.buttons["stats.range.last30"]
        reveal(recent, in: app)
        recent.tap()
        waitLabel("shell.fixture.stats.loads", equals: "2", in: app)
        changeTheme(to: "redCarpet", in: app)
        XCTAssertEqual(recent.value as? String, "Ausgewählt")
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "2")
        app.buttons["shell.fixture.stats.release"].tap()

        let movie = openTimeline(in: app)
        movie.tap()
        let detail = app.navigationBars["Lokaler Statistikfilm 1"]
        XCTAssertTrue(detail.waitForExistence(timeout: 8))
        let back = detail.buttons.element(boundBy: 0)
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(app.navigationBars["Timeline"].waitForExistence(timeout: 5))
        XCTAssertTrue(movie.waitForExistence(timeout: 5))
    }

    @MainActor
    func testGoalsAndTimelineUseTheSelectedTheme() {
        let app = launchStatistics(theme: "driveIn")
        app.buttons["shell.fixture.stats.release"].tap()
        openGlobalDestination("Ziele", navigationTitle: "Ziele", in: app)
        let year = String(Calendar.current.component(.year, from: Date()))
        let heading = app.staticTexts["Jahresziel \(year)"]
        XCTAssertTrue(heading.waitForExistence(timeout: 5))
        capture("Ziele", theme: "driveIn", in: app)
        changeTheme(to: "redCarpet", in: app)
        XCTAssertTrue(heading.exists)
        XCTAssertEqual(app.buttons["Jahr auswählen"].value as? String, year)
        capture("Ziele", theme: "redCarpet", in: app)

        let movie = openTimeline(in: app)
        let summary = movie.label
        capture("Timeline", theme: "redCarpet", in: app)
        changeTheme(to: "driveIn", in: app)
        XCTAssertTrue(app.navigationBars["Timeline"].exists)
        XCTAssertEqual(movie.label, summary)
        capture("Timeline", theme: "driveIn", in: app)
    }

    @MainActor
    private func launchStatistics(theme: String) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-stats-progress", "-shell-ui-stats-theme", theme])
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        waitLabel("shell.fixture.stats.selectedPeople", equals: "80", in: app)
        XCTAssertEqual(app.buttons["shell.fixture.stats.theme"].value as? String, theme)
        return app
    }

    @MainActor
    private func changeTheme(to theme: String, in app: XCUIApplication) {
        let keys = ["profileName", "groupID", "activationID", "selectedTab", "statsPathCount", "stats.loads"]
        let before = keys.map { app.staticTexts["shell.fixture.\($0)"].label }
        let button = app.buttons["shell.fixture.stats.theme"]
        XCTAssertTrue(button.isHittable)
        button.tap()
        let switched = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", theme), object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [switched], timeout: 8), .completed)
        XCTAssertEqual(keys.map { app.staticTexts["shell.fixture.\($0)"].label }, before)
    }

    @MainActor
    private func openTimeline(in app: XCUIApplication) -> XCUIElement {
        openGlobalDestination("Timeline", navigationTitle: "Timeline", in: app)
        // Film 1 was watched yesterday, even at the turn of the year.
        let watched = Date().addingTimeInterval(-86_400)
        let year = app.buttons[String(Calendar.current.component(.year, from: watched))]
        XCTAssertTrue(year.waitForExistence(timeout: 5))
        reveal(year, in: app)
        year.tap()
        let movie = app.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH %@ AND label CONTAINS %@", "Lokaler Statistikfilm 1, 2026,", "Kino"
        )).firstMatch
        reveal(movie, in: app)
        XCTAssertTrue(movie.isHittable)
        return movie
    }

    @MainActor
    private func capture(_ page: String, theme: String, in app: XCUIApplication) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-THEMES-PR10-\(page)-\(theme)"
        image.lifetime = .keepAlways
        add(image)
    }
}
