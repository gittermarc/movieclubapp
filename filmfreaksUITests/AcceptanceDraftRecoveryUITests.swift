import XCTest

final class AcceptanceDraftRecoveryUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testCalendarSheetDismissesBeforeRatingAndRestoresTheConfirmedDraftAfterRelaunch() {
        let app = launchAcceptance(phase: "started")
        openAcceptanceCalendarEvent(in: app)
        completeAcceptanceNight(in: app)
        let operation = app.staticTexts["shell.fixture.acceptance.completionOperation"].label
        openAcceptanceRating(in: app)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        XCTAssertFalse(app.buttons["movieNight.completion.rate"].exists)
        waitLabel("shell.fixture.acceptance.sheet.detailInstanceCount", equals: "0", in: app)
        let raw = "  Noch nicht abgegebener Filmabendtext.\n\nZweiter Absatz bleibt erhalten.  "
        writeAcceptanceComment(raw, in: app)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Kalender"].exists)
        acceptanceStatus("ratingCount", equals: "0", in: app)
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("completionOperation", equals: operation, in: app)
        acceptanceStatus("movieLocation", equals: "watched", in: app)
        openAcceptanceCalendarEvent(in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.open"].exists)
        openAcceptanceRating(in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].waitForExistence(timeout: 5))
        assertAcceptanceComment(raw, in: app)
        waitLabel("shell.fixture.acceptance.sheet.ratingCount", equals: "0", in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 5))
        acceptanceStatus("completionOperation", equals: operation, in: app)
        acceptanceStatus("ratingCount", equals: "0", in: app)
    }
}
