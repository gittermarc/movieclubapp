import XCTest

extension AcceptanceReminderUITests {
    @MainActor
    func schedulePersonalReminder(arguments: [String] = [], requestPermission: Bool = false) -> XCUIApplication {
        var flags = ["-shell-ui-personal-reminders", "-shell-ui-reminder-handoff"] + arguments
        if requestPermission { flags.append("-reminder-permission-not-determined") }
        let app = launchClub(arguments: flags)
        waitLabel("shell.fixture.reminders.ready", equals: "ready", in: app)
        waitLabel("shell.fixture.reminders.prompts", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.desired", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.receipts", equals: "0", in: app)
        tapClub("next-night", in: app)
        let open = app.buttons["movieNight.personalReminder.open"]
        reveal(open, in: app)
        open.tap()
        let close = app.buttons["movieNight.personalReminder.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        let choice = app.buttons["movieNight.personalReminder.choice.twoHours"]
        reveal(choice, in: app)
        XCTAssertTrue(choice.isEnabled)
        choice.tap()
        app.buttons["movieNight.personalReminder.save"].tap()
        let status = app.staticTexts["movieNight.personalReminder.status"]
        // The form lazily mounts rows. The permission action sits below the
        // status and can move it off screen on a compact device.
        if !status.exists { reveal(app.staticTexts["movieNight.personalReminder.savedChoice"], in: app) }
        if requestPermission {
            waitLabel("movieNight.personalReminder.status", equals: "Berechtigung fehlt", in: app)
            let allow = app.buttons["movieNight.personalReminder.permission"]
            reveal(allow, in: app)
            XCTAssertTrue(allow.isEnabled)
            allow.tap()
            XCTAssertTrue(allow.waitForNonExistence(timeout: 5))
            revealByScrolling(status, in: app, attempts: 40, initiallyForward: false)
            XCTAssertEqual(app.staticTexts.matching(identifier: "movieNight.personalReminder.status").count, 1)
        }
        waitLabel("movieNight.personalReminder.status", equals: "Beim System hinterlegt", in: app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        closeMovieNight(in: app)
        waitForReminderFiles(in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "1", in: app)
        waitLabel("shell.fixture.reminders.prompts", equals: requestPermission ? "1" : "0", in: app)
        return app
    }

    @MainActor
    func waitForReminderFiles(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.reminders.ready", equals: "ready", in: app)
        waitLabel("shell.fixture.reminders.desired", equals: "1", in: app)
        waitLabel("shell.fixture.reminders.receipts", equals: "1", in: app)
    }

    @MainActor
    func enterRatingDraft(_ text: String, failingWrites: Bool = false, in app: XCUIApplication) {
        selectTab("Filme", rawValue: "movies", in: app)
        fixtureAction("rating", in: app)
        let comment = app.textViews["rating.editor.comment"]
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        if failingWrites { app.buttons["shell.fixture.rating.draftFailure"].tap() }
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(text)
        XCTAssertEqual(comment.value as? String, text)
    }

    @MainActor
    func assertRatingDraft(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        reveal(comment, in: app)
        let exactText = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [exactText], timeout: 8), .completed)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
    }

    @MainActor
    func assertPersonalDestination(deliveries: Int, in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Isolierter Club-Termin 1"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushEnqueueCount", equals: String(deliveries), in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
