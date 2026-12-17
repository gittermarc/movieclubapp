import XCTest

final class ClubHomeNavigationUITests: ClubHomeUITestCase {
    @MainActor
    func testNextNightHasPriorityAndOpensTheExistingResponseFlow() {
        let app = launchClub()
        let next = app.buttons["shell.club.next-night"]
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        XCTAssertTrue(next.label.contains("geplant") || next.label.contains("Geplant"))
        XCTAssertTrue(next.label.contains("Du hast zugesagt"))
        let personal = app.staticTexts["Für dich"]
        reveal(personal, in: app)
        let nightHeading = app.staticTexts["Nächster Filmabend"]
        if abs(nightHeading.frame.minY - personal.frame.minY) < 2 {
            // Wide composition: the complete Filmabend card is the first column.
            XCTAssertLessThan(nightHeading.frame.minX, personal.frame.minX)
        } else {
            // Narrow composition: every primary Filmabend action precedes tasks.
            XCTAssertLessThan(next.frame.minY, personal.frame.minY)
        }
        tapClub("next-night", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Dabei"].exists)
        XCTAssertTrue(app.buttons["Nein"].exists)
        XCTAssertTrue(app.buttons["Offen"].exists)
        closeMovieNight(in: app)

        tapClub("pending.\(firstPendingNightID)", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        let accept = app.buttons["Dabei"]
        reveal(accept, in: app)
        accept.tap()
        closeMovieNight(in: app)
        XCTAssertTrue(app.buttons["shell.club.pending.\(firstPendingNightID)"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testAllPendingResponsesUsesAClubSubpageAndExistingDetailSheet() {
        let app = launchClub()
        tapClub("all-responses", in: app)
        XCTAssertTrue(app.navigationBars["Offene Antworten"].waitForExistence(timeout: 5))
        let rows = app.scrollViews["shell.club.responses-list"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.pending."))
        XCTAssertEqual(rows.count, 3)
        let last = app.buttons["shell.club.pending.77777777-7777-4777-8777-777777777704"]
        reveal(last, in: app)
        last.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Isolierter Club-Termin 4"].exists)
        closeMovieNight(in: app)
        XCTAssertTrue(app.navigationBars["Offene Antworten"].exists)
    }

    @MainActor
    func testHomeRatingUsesTheSharedHostAndPreservesAnUnsubmittedDraft() {
        let app = launchClub()
        tapClub("rating.\(missingMovieID)", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Persönlicher Club-Entwurf ohne Abgabe.")
        app.buttons["shell.fixture.rating.activity"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        returnToClubHome(in: app)
        // A staged draft replaces its ordinary entry in the missing preview.
        tapClub("draft.resume.\(missingMovieID)", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, "Persönlicher Club-Entwurf ohne Abgabe.")
    }

    @MainActor
    func testActivityGoalsInsightCalendarAndRouletteOpenTheProductiveDestinations() {
        let app = launchClub()
        for (action, title) in [("calendar", "Kalender"), ("roulette", "Filmroulette"),
                                ("activity", "Aktivität")] {
            tapClub(action, in: app)
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 8))
            returnToClubHome(in: app)
        }
        tapClub("yearly-goal", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        XCTAssertTrue(app.navigationBars["Ziele"].waitForExistence(timeout: 8))
        returnToClubHome(in: app)
        tapClub("insight", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Geschmack & Dynamik"].waitForExistence(timeout: 8))
    }
}
