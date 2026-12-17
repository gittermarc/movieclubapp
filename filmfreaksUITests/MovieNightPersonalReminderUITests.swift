import XCTest

/// Runs only the existing isolated shell with injected clock, storage, client,
/// and permission reader. It never opens a real notification dialog.
final class MovieNightPersonalReminderUITests: ClubHomeUITestCase {
    @MainActor
    func testOrdinaryMemberCanSaveFromClubAndCheckTheWishInPlanning() {
        let app = launchReminders()
        tapClub("next-night", in: app)
        openReminder(in: app)
        XCTAssertTrue(app.staticTexts["movieNight.personalReminder.profile"].label.contains("322334E4-7671-4443-B50B-D159BEE8EC05"))
        select("twoHours", in: app)
        app.buttons["movieNight.personalReminder.save"].tap()
        exposeSavedReminder(in: app)
        waitLabel("movieNight.personalReminder.status", equals: "Beim System hinterlegt", in: app)
        app.buttons["movieNight.personalReminder.close"].tap()
        closeMovieNight(in: app)
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        openOverview(in: app)
        XCTAssertTrue(app.staticTexts["movieNight.reminderOverview.scope"].label.contains("322334E4-7671-4443-B50B-D159BEE8EC05"))
        let entry = app.buttons["movieNight.reminderOverview.open.\(nextNightID)"]
        reveal(entry, in: app)
        entry.tap()
        XCTAssertTrue(app.buttons["movieNight.personalReminder.close"].waitForExistence(timeout: 5))
        select("off", in: app)
        app.buttons["movieNight.personalReminder.save"].tap()
        exposeSavedReminder(in: app)
        waitLabel("movieNight.personalReminder.status", equals: "Wunsch aus", in: app)
        app.buttons["movieNight.personalReminder.close"].tap()
        XCTAssertTrue(app.navigationBars["Erinnerungswünsche"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testStandaloneCalendarDetailAlsoLetsANonProposerChooseAReminder() {
        let app = launchReminders()
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        selectCalendarNightDay(in: app)
        let row = app.buttons["movieNight.calendar.event.\(nextNightID)"]
        reveal(row, in: app)
        row.tap()
        openReminder(in: app)
        select("thirtyMinutes", in: app)
        app.buttons["movieNight.personalReminder.save"].tap()
        exposeSavedReminder(in: app)
        waitLabel("movieNight.personalReminder.status", equals: "Beim System hinterlegt", in: app)
        app.buttons["movieNight.personalReminder.close"].tap()
        closeMovieNight(in: app)
        waitLabel("shell.fixture.reminders.desired", equals: "1", in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "1", in: app)
    }

    @MainActor
    func testUnsavedChoiceCanBeKeptOrExplicitlyDiscarded() {
        let app = launchReminders()
        tapClub("next-night", in: app)
        openReminder(in: app)
        select("twentyFourHours", in: app)
        app.buttons["movieNight.personalReminder.close"].tap()
        let keep = app.buttons["Weiter bearbeiten"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.tap()
        XCTAssertEqual(app.buttons["movieNight.personalReminder.choice.twentyFourHours"].value as? String, "Ausgewählt")
        app.buttons["movieNight.personalReminder.close"].tap()
        let discard = app.buttons["Auswahl verwerfen und schließen"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(app.buttons["movieNight.personalReminder.open"].waitForExistence(timeout: 5))
        closeMovieNight(in: app)
        waitLabel("shell.fixture.reminders.desired", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "0", in: app)
    }

    @MainActor
    func testDeniedPermissionPreservesTheWishAndOffersSettingsWithoutPrompting() {
        let app = launchReminders(arguments: ["-reminder-permission-denied"])
        tapClub("next-night", in: app)
        openReminder(in: app)
        select("twoHours", in: app)
        app.buttons["movieNight.personalReminder.save"].tap()
        exposeSavedReminder(in: app)
        waitLabel("movieNight.personalReminder.status", equals: "Mitteilungen nicht erlaubt", in: app)
        let settings = app.buttons["movieNight.personalReminder.settings"]
        reveal(settings, in: app)
        settings.tap()
        app.buttons["movieNight.personalReminder.close"].tap()
        closeMovieNight(in: app)
        waitLabel("shell.fixture.reminders.desired", equals: "1", in: app)
        waitLabel("shell.fixture.reminders.pending", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.prompts", equals: "0", in: app)
        waitLabel("shell.fixture.reminders.settings", equals: "1", in: app)
    }

    @MainActor
    private func exposeSavedReminder(in app: XCUIApplication) {
        // Same lazy form and adjacent row as in AcceptanceReminderUITests.
        if !app.staticTexts["movieNight.personalReminder.status"].exists {
            reveal(app.staticTexts["movieNight.personalReminder.savedChoice"], in: app)
        }
    }

    @MainActor
    private func launchReminders(arguments: [String] = []) -> XCUIApplication {
        let app = launchClub(arguments: ["-shell-ui-personal-reminders"] + arguments)
        waitLabel("shell.fixture.reminders.ready", equals: "ready", in: app)
        return app
    }

    @MainActor
    private func openReminder(in app: XCUIApplication) {
        let open = app.buttons["movieNight.personalReminder.open"]
        reveal(open, in: app)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        XCTAssertTrue(app.buttons["movieNight.personalReminder.close"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func select(_ lead: String, in app: XCUIApplication) {
        let choice = app.buttons["movieNight.personalReminder.choice.\(lead)"]
        reveal(choice, in: app)
        XCTAssertTrue(choice.isEnabled)
        choice.tap()
    }

    @MainActor
    private func openOverview(in app: XCUIApplication) {
        let open = app.buttons["movieNight.planning.reminders"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(app.navigationBars["Erinnerungswünsche"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func selectCalendarNightDay(in app: XCUIApplication) {
        // Grid and compact agenda expose the same day semantics. The first
        // populated fixture day owns nextNightID, independent of device zone.
        let button = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
            "movieNight.calendar.day.", "1 Filmabend")).firstMatch
        reveal(button, in: app)
        button.tap()
    }
}
