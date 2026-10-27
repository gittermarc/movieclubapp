import XCTest

/// The existing isolated host exercises the real Shell, inbox and Quickstart sheet.
final class AppStartupPresentationUITests: AppShellUITestCase {
    private let movieID = "A29D3723-EF99-4F96-BD93-A221C603A400"

    @MainActor
    func testHeldCompletionKeepsEarlyPushBufferedBeforeQuickstartAndActualSheetEnd() {
        let app = launchShell(arguments: ["-shell-ui-hold-startup-completion",
            "-shell-ui-hold-ready", "-shell-ui-early-push", "-shell-ui-quickstart",
            "-shell-ui-push-scenario", "movie"])
        waitLabel("shell.fixture.startup.phase", equals: "fading", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "false", in: app)
        waitLabel("shell.fixture.startup.quickstartOwner", equals: "none", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label

        fixtureAction("ready", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "false", in: app)
        waitLabel("shell.fixture.startup.phase", equals: "fading", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        XCTAssertFalse(app.navigationBars["Willkommen"].exists)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)

        app.buttons["shell.fixture.startup.release"].tap()
        let quickstart = app.navigationBars["Willkommen"]
        XCTAssertTrue(quickstart.waitForExistence(timeout: 8))
        waitLabel("shell.fixture.startup.sheet.quickstartOwner", equals: "owned", in: app)
        waitLabel("shell.fixture.startup.sheet.pendingPushCount", equals: "1", in: app)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(quickstart.waitForNonExistence(timeout: 8))

        waitLabel("shell.fixture.startup.phase", equals: "released", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "true", in: app)
        waitLabel("shell.fixture.startup.quickstartOwner", equals: "none", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)

        app.buttons["shell.fixture.startup.release"].tap()
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        XCUIDevice.shared.press(.home)
        app.activate()
        waitLabel("shell.fixture.startup.phase", equals: "released", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        XCTAssertFalse(app.navigationBars["Willkommen"].exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    @MainActor
    func testCompletionDoesNotOverrideTheExistingHeldReadinessControl() {
        let app = launchShell(arguments: ["-shell-ui-hold-startup-completion",
            "-shell-ui-hold-ready", "-shell-ui-early-push", "-shell-ui-push-scenario", "movie"])
        waitLabel("shell.fixture.startup.phase", equals: "fading", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        app.buttons["shell.fixture.startup.release"].tap()
        waitLabel("shell.fixture.startup.phase", equals: "released", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "false", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)

        fixtureAction("ready", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "true", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        XCTAssertTrue(app.buttons["rating.editor.open"].waitForExistence(timeout: 5))
    }
}
