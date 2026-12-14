import CoreGraphics
import XCTest

final class AcceptanceCompletionRatingUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testExplicitFilmChoiceReachesBegunHomeFocusCompletionAndSaveAndContinue() {
        let app = launchAcceptance(phase: "film-selection")
        acceptanceAction("polls", in: app)
        let poll = app.buttons["movieNight.polls.row.\(acceptanceFilmPollID)"]
        reveal(poll, in: app)
        poll.tap()
        let open = app.buttons["movieNight.filmPoll.openFinalization"]
        reveal(open, in: app)
        open.tap()
        let choice = app.buttons["movieNight.filmPoll.finalize.option.\(acceptanceFilmOptionID)"]
        reveal(choice, in: app)
        XCTAssertTrue(choice.isEnabled)
        choice.tap()
        let confirm = app.buttons["movieNight.filmPoll.finalize.confirm"]
        reveal(confirm, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.filmPoll.finalize.confirm").count, 1)
        XCTAssertTrue(confirm.isEnabled)
        confirm.tap()
        let explicitChoice = app.buttons["Diesen Film festlegen"]
        XCTAssertTrue(explicitChoice.waitForExistence(timeout: 5))
        explicitChoice.tap()
        let finished = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Fertig"), object: confirm)
        XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 8), .completed)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("eventID", equals: acceptanceEventID, in: app)
        acceptanceStatus("movieLocation", equals: "backlog", in: app)
        confirm.tap()
        let overview = app.navigationBars["Filmabstimmung"].buttons["Zur Übersicht"]
        XCTAssertTrue(overview.waitForExistence(timeout: 5))
        overview.tap()
        XCTAssertTrue(app.scrollViews["movieNight.polls.list"].waitForExistence(timeout: 5))
        let backToClub = app.navigationBars["Abstimmungen"].buttons["Club"]
        XCTAssertTrue(backToClub.waitForExistence(timeout: 5))
        backToClub.tap()
        waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)
        acceptanceAction("advanceClock", in: app)
        let focus = app.buttons["shell.club.next-night"]
        positionNightAction(focus, in: app, scroll: app.scrollViews["shell.tab.club"], onClub: true)
        XCTAssertTrue(focus.waitForExistence(timeout: 5))
        let begun = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "Beginn ist erreicht"), object: focus)
        XCTAssertEqual(XCTWaiter.wait(for: [begun], timeout: 8), .completed)
        XCTAssertTrue(focus.label.contains(acceptanceMovieTitle))
        XCTAssertEqual(app.buttons.matching(identifier: "shell.club.next-night").count, 1)
        XCTAssertTrue(focus.isEnabled)
        XCTAssertTrue(focus.isHittable)
        focus.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        guard app.navigationBars["Filmabend"].waitForExistence(timeout: 5) else {
            let path = app.staticTexts["shell.fixture.clubPathCount"]
            let event = app.staticTexts["shell.fixture.acceptance.openedEvent"]
            XCTFail("Filmabend fehlt nach dem Club-Tap. Pfadtiefe \(path.exists ? path.label : "-"), "
                + "Ziel \(event.exists ? event.label : "-"), Hinweis \(app.alerts.firstMatch.exists).")
            return
        }
        waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
        acceptanceStatus("openedEvent", equals: acceptanceEventID, in: app)
        completeAcceptanceNight(in: app)
        let operation = app.staticTexts["shell.fixture.acceptance.completionOperation"].label
        openAcceptanceRating(in: app)
        waitLabel("shell.fixture.acceptance.sheet.selectedTab", equals: "club", in: app)
        let text = "Gemeinsam angesehen und als vollständigen Textbeitrag gespeichert."
        writeAcceptanceComment(text, in: app)
        let next = app.buttons["rating.editor.saveAndContinue"]
        assertPinnedAction(next, in: app)
        XCTAssertEqual(next.label, "Speichern & weiter")
        XCTAssertTrue(next.isEnabled)
        next.tap()
        // The previous title may still exist during the sheet handoff.
        waitLabel("shell.fixture.acceptance.sheet.movieID", equals: acceptanceNextID, in: app)
        waitLabel("rating.flow.movieTitle", equals: acceptanceNextTitle, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        waitLabel("shell.fixture.acceptance.sheet.ratingCount", equals: "1", in: app)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["shell.fixture.acceptance.sheet.movieID"].waitForNonExistence(timeout: 5))
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        acceptanceStatus("openedEvent", equals: acceptanceEventID, in: app)
        acceptanceStatus("ratingCount", equals: "1", in: app)
        acceptanceStatus("textOnly", equals: "true", in: app)
        acceptanceStatus("lastComment", equals: text, in: app)
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("completionOperation", equals: operation, in: app)
        acceptanceStatus("movieLocation", equals: "watched", in: app)
        acceptanceStatus("ratingCount", equals: "1", in: app)
        acceptanceStatus("textOnly", equals: "true", in: app)
        acceptanceStatus("lastComment", equals: text, in: app)
    }
}
