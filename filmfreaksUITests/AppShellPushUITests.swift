import XCTest

final class AppShellPushUITests: AppShellUITestCase {
    @MainActor
    func testPushQueuedBeforeReadinessOpensActivityOnceAndLaterPushWorksFromEveryTab() {
        let app = launchShell(arguments: ["-shell-ui-hold-ready", "-shell-ui-early-push"])
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        XCTAssertFalse(app.navigationBars["Aktivität"].exists)
        fixtureAction("ready", in: app)
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)

        for (title, identity) in [("Filme", "movies"), ("Entdecken", "discover"), ("Statistik", "stats"), ("Club", "club")] {
            selectTab(title, rawValue: identity, in: app)
            fixtureAction("push", in: app)
            waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
            XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
            waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        }
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        XCTAssertFalse(app.navigationBars["Aktivität"].exists)
    }

    @MainActor
    func testQuickstartRetainsEarlyPushAndItsExistingProgressAcrossRelaunch() {
        let app = launchShell(arguments: ["-shell-ui-quickstart", "-shell-ui-early-push"])
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.navigationBars["Aktivität"].exists)
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        selectTab("Club", rawValue: "club", in: app)
        XCTAssertFalse(app.navigationBars["Willkommen"].exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.navigationBars["Willkommen"].exists)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
    }

    @MainActor
    func testOrdinaryNewLaunchStartsInClub() {
        let app = launchShell()
        selectTab("Statistik", rawValue: "stats", in: app)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        XCTAssertTrue(app.buttons["shell.club.calendar"].exists)
    }
}
