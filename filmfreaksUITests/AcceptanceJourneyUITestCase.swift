import XCTest

/// Every test owns one isolated session; only explicit relaunches reuse its files.
class AcceptanceJourneyUITestCase: ClubHomeUITestCase {
    let acceptanceDatePollID = "0A110000-0000-4000-8000-000000000001"
    let acceptanceEventID = "0A110000-0000-4000-8000-000000000002"
    let acceptanceDateOptionID = "0A110000-0000-4000-8000-000000000003"
    let acceptanceFilmPollID = "0A110000-0000-4000-8000-000000000020"
    let acceptanceFilmOptionID = "0A110000-0000-4000-8000-000000000021"
    let acceptanceMovieID = "5AD68207-8C90-4690-BD61-14A741EC5DCB"
    let acceptanceNextID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    let acceptanceMovieTitle = "Lokaler Backlogfilm"
    let acceptanceNextTitle = "Lokaler Shell-Testfilm"

    @MainActor
    func launchAcceptance(phase: String) -> XCUIApplication {
        let app = launchShell(arguments: ["-abschluss-acceptance", phase])
        waitForAcceptance(in: app)
        return app
    }

    @MainActor
    func waitForAcceptance(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.acceptance.state", equals: "ready", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.acceptance.error"].exists)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }

    @MainActor
    func acceptanceAction(_ action: String, in app: XCUIApplication) {
        let button = app.buttons["shell.fixture.acceptance.\(action)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.isHittable)
        button.tap()
    }

    @MainActor
    func acceptanceStatus(_ key: String, equals value: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.acceptance.\(key)", equals: value, in: app)
    }

    @MainActor
    func openAcceptanceCalendarEvent(in app: XCUIApplication) {
        acceptanceAction("calendar", in: app)
        let row = app.buttons["movieNight.calendar.event.\(acceptanceEventID)"]
        reveal(row, in: app)
        row.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func revealNightAction(_ button: XCUIElement, in app: XCUIApplication,
                                   openingCompletion: Bool = false) {
        let detail = app.scrollViews["movieNight.detail.scroll"]
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        positionNightAction(button, in: app, scroll: detail, openingCompletion: openingCompletion)
        XCTAssertTrue(button.isHittable)
    }

    @MainActor
    func completeAcceptanceNight(in app: XCUIApplication) {
        let open = app.buttons["movieNight.completion.open"]
        revealNightAction(open, in: app, openingCompletion: true)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        let confirm = app.buttons["movieNight.completion.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        assertPinnedAction(confirm, in: app)
        XCTAssertTrue(confirm.isEnabled)
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 8))
        acceptanceStatus("movieLocation", equals: "watched", in: app)
        let operation = app.staticTexts["shell.fixture.acceptance.completionOperation"]
        XCTAssertTrue(operation.waitForExistence(timeout: 5))
        XCTAssertNotEqual(operation.label, "none")
        XCTAssertFalse(app.buttons["movieNight.completion.open"].exists)
    }

    @MainActor
    func openAcceptanceRating(in app: XCUIApplication) {
        let rate = app.buttons["movieNight.completion.rate"]
        revealNightAction(rate, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.completion.rate").count, 1)
        XCTAssertTrue(rate.isEnabled)
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        waitLabel("rating.flow.movieTitle", equals: acceptanceMovieTitle, in: app)
        waitLabel("shell.fixture.acceptance.sheet.movieID", equals: acceptanceMovieID, in: app)
        waitLabel("shell.fixture.acceptance.sheet.ratingCount", equals: "0", in: app)
    }

    @MainActor
    func writeAcceptanceComment(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(text)
        XCTAssertEqual(comment.value as? String, text)
    }

    @MainActor
    func assertAcceptanceComment(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", text), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed)
    }
}
