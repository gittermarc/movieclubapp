import XCTest

/// The reminder comes from the local client's accepted add. The real shell
/// owns presentation, checkpoint and navigation.
final class AcceptanceReminderUITests: ClubHomeUITestCase {
    @MainActor
    func testDuplicateWarmTapWaitsForDiskAndRestoresLastInputAfterRelaunch() {
        let app = schedulePersonalReminder(arguments: ["-shell-ui-hold-checkpoint"])
        let text = "Mein noch offener Beitrag.\nLetzte Eingabe vor dem Hinweis."
        enterRatingDraft(text, in: app)
        app.buttons["shell.fixture.rating.push"].tap()
        waitLabel("shell.fixture.rating.writeHeld", equals: "1", in: app)
        let progress = app.descendants(matching: .any).matching(identifier: "shell.rating.navigationCheckpoint").firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        XCTAssertFalse(app.buttons["shell.rating.retryNavigation"].exists)
        app.buttons["shell.fixture.rating.releaseDraft"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        assertPersonalDestination(deliveries: 2, in: app)

        app.terminate()
        app.launchArguments.removeAll { $0 == "-shell-ui-hold-checkpoint" }
        app.launch()
        waitForReminderFiles(in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "0", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        fixtureAction("rating", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].waitForExistence(timeout: 5))
        assertRatingDraft(text, in: app)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testFailedReminderCheckpointKeepsTheEditorUntilExplicitRetry() {
        let app = schedulePersonalReminder()
        let text = "Dieser Entwurf bleibt auch bei einem Schreibfehler erhalten."
        enterRatingDraft(text, failingWrites: true, in: app)
        app.buttons["shell.fixture.rating.push"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        assertRatingDraft(text, in: app)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        XCTAssertTrue(retry.isHittable)
        retry.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        assertPersonalDestination(deliveries: 2, in: app)
        closeMovieNight(in: app)
        fixtureAction("rating", in: app)
        assertRatingDraft(text, in: app)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
    }

    @MainActor
    func testEarlyPersonalTapWaitsForLocalReadinessSplashAndQuickstartDismissal() {
        let app = schedulePersonalReminder(requestPermission: true)
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reminder-permission-not-determined" }
        app.launchArguments += ["-shell-ui-early-push", "-shell-ui-hold-startup-completion",
                                "-shell-ui-quickstart", "-shell-ui-hold-ready"]
        app.launch()
        waitLabel("shell.fixture.reminders.readHeld", equals: "1", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        app.buttons["shell.fixture.reminders.releaseRead"].tap()
        waitForReminderFiles(in: app)
        waitLabel("shell.fixture.reminders.readHeld", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.prompts", equals: "0", in: app)
        waitLabel("shell.fixture.startup.phase", equals: "fading", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        fixtureAction("ready", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "false", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
        XCTAssertFalse(app.navigationBars["Willkommen"].exists)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)

        app.buttons["shell.fixture.startup.release"].tap()
        let quickstart = app.navigationBars["Willkommen"]
        XCTAssertTrue(quickstart.waitForExistence(timeout: 8))
        waitLabel("shell.fixture.startup.sheet.quickstartOwner", equals: "owned", in: app)
        waitLabel("shell.fixture.startup.sheet.pendingPushCount", equals: "1", in: app)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(quickstart.waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.startup.phase", equals: "released", in: app)
        waitLabel("shell.fixture.startup.ready", equals: "true", in: app)
        waitLabel("shell.fixture.startup.quickstartOwner", equals: "none", in: app)
        assertPersonalDestination(deliveries: 1, in: app)
    }
}
