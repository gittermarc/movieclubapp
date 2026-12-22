import Foundation
import XCTest

extension MovieNightThemeUITests {
    @MainActor
    func testFinalizedDateStaysLockedAndUnsavedFilmFavoriteSurvivesAppearanceChanges() {
        let app = launchShell(arguments: [
            "-abschluss-acceptance", "film-selection", "-shell-ui-night-theme", "redCarpet"
        ])
        waitLabel("shell.fixture.acceptance.state", equals: "ready", in: app)
        expectNightTheme("redCarpet", in: app)
        app.buttons["shell.fixture.acceptance.polls"].tap()
        let datePoll = app.buttons["movieNight.polls.row.0A110000-0000-4000-8000-000000000001"]
        reveal(datePoll, in: app)
        datePoll.tap()
        let result = app.buttons["movieNight.poll.result.open"]
        for style in ["redCarpet", "driveIn"] {
            reveal(result, in: app)
            XCTAssertTrue(result.isEnabled)
            XCTAssertFalse(app.buttons["movieNight.poll.finalize.open"].exists)
            XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].exists)
            XCTAssertEqual(app.buttons.matching(NSPredicate(
                format: "identifier BEGINSWITH %@", "movieNight.poll.choice.")).count, 0)
            waitLabel("shell.fixture.acceptance.eventCount", equals: "1", in: app)
            captureNight(style, "Termin-Ergebnis", in: app)
            if style == "redCarpet" { switchNightTheme(from: style, in: app) }
        }
        app.buttons["movieNight.poll.detail.close"].tap()
        let filmPoll = app.buttons["movieNight.polls.row.0A110000-0000-4000-8000-000000000020"]
        reveal(filmPoll, in: app)
        filmPoll.tap()
        let favorite = app.buttons["movieNight.filmPoll.favorite.0A110000-0000-4000-8000-000000000022"]
        reveal(favorite, in: app)
        XCTAssertEqual(favorite.value as? String, "Nicht ausgewählt")
        favorite.tap()
        for style in ["driveIn", "redCarpet"] {
            reveal(favorite, in: app)
            XCTAssertEqual(favorite.value as? String, "Ausgewählt")
            XCTAssertTrue(app.buttons["movieNight.filmPoll.saveFavorites"].isEnabled)
            captureNight(style, "Filmwahl-Entwurf", in: app)
            if style == "driveIn" { switchNightTheme(from: style, in: app) }
        }
        waitLabel("shell.fixture.acceptance.eventID", equals: "0A110000-0000-4000-8000-000000000002", in: app)
        waitLabel("shell.fixture.acceptance.ratingCount", equals: "0", in: app)
    }

    @MainActor
    func testStoredWishIsNotRescheduledOnThemeChange() {
        let app = launchClub(arguments: ["-shell-ui-personal-reminders", "-shell-ui-night-theme", "redCarpet"])
        waitLabel("shell.fixture.reminders.ready", equals: "ready", in: app)
        expectNightTheme("redCarpet", in: app)
        tapClub("next-night", in: app)
        let open = app.buttons["movieNight.personalReminder.open"]
        reveal(open, in: app)
        open.tap()
        let choice = app.buttons["movieNight.personalReminder.choice.twoHours"]
        reveal(choice, in: app)
        choice.tap()
        app.buttons["movieNight.personalReminder.save"].tap()
        if !app.staticTexts["movieNight.personalReminder.status"].exists {
            reveal(app.staticTexts["movieNight.personalReminder.savedChoice"], in: app)
        }
        waitLabel("movieNight.personalReminder.status", equals: "Beim System hinterlegt", in: app)
        let close = app.buttons["movieNight.personalReminder.close"]
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        for style in ["redCarpet", "driveIn"] {
            waitLabel("shell.fixture.reminders.desired", equals: "1", in: app)
            waitLabel("shell.fixture.reminders.pending", equals: "1", in: app)
            waitLabel("shell.fixture.reminders.prompts", equals: "0", in: app)
            reveal(open, in: app)
            captureNight(style, "Erinnerung", in: app)
            if style == "redCarpet" { switchNightTheme(from: style, in: app) }
        }
        open.tap()
        reveal(choice, in: app)
        XCTAssertEqual(choice.value as? String, "Ausgewählt")
    }
}
