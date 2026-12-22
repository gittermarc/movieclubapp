import XCTest

extension MovieSearchThemeUITests {
    @MainActor
    func launchDiscover(_ theme: String, arguments: [String] = [
        "-shell-ui-discovery-refinement", "-shell-ui-search-viewport"
    ]) -> XCUIApplication {
        let app = launchShell(arguments: arguments + ["-shell-ui-search-theme", theme])
        selectTab("Entdecken", rawValue: "discover", in: app)
        expectTheme(theme, in: app)
        XCTAssertTrue(app.textFields["discover.search.field"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.scrollViews["discover.scroll"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func expectTheme(_ theme: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.theme.resolved",
                  equals: theme == "redCarpet" ? "redCarpet-dark" : "driveIn-light", in: app)
    }

    @MainActor
    func changeTheme(to theme: String, pages: String, focus: String = "idle", in app: XCUIApplication) {
        let prefix = "shell.fixture.searchTheme."
        let change = app.buttons[prefix + "change"]
        XCTAssertTrue(change.isHittable)
        change.tap()
        waitLabel(prefix + "result", equals: "baseline", in: app)
        waitLabel(prefix + "pages", equals: pages, in: app)
        waitLabel(prefix + "focus", equals: focus, in: app)
        expectTheme(theme, in: app)
        let compare = app.buttons[prefix + "compare"]
        XCTAssertTrue(compare.isHittable)
        compare.tap()
        waitLabel(prefix + "result", equals: "unchanged", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "discover", in: app)
        XCTAssertEqual(app.textFields.matching(identifier: "discover.search.field").count, 1)
    }

    @MainActor
    func showDiscover(_ target: XCUIElement, in app: XCUIApplication, results: Bool = false,
                      forward: Bool = true) {
        let scroll = app.scrollViews[results ? "discover.results.scroll" : "discover.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        revealInViewport(target, name: "PR07-Entdecken", scroll: scroll, in: app, attempts: 32,
                         inset: app.buttons["discover.search.scan"], initiallyForward: forward)
    }

    @MainActor
    func capture(_ theme: String, _ scene: String, in app: XCUIApplication) {
        expectTheme(theme, in: app)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-Themes-PR07-\(theme)-\(scene)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
