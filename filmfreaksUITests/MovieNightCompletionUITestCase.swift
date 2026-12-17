import XCTest

class MovieNightCompletionUITestCase: ClubHomeAdaptiveUITestCase {
    let completionBacklogID = "5AD68207-8C90-4690-BD61-14A741EC5DCB"
    let alternativeID = "99900000-0000-4000-8000-000000000005"

    @MainActor
    func openCompletion(in app: XCUIApplication, calendar: Bool = false) {
        if calendar {
            app.buttons["shell.fixture.completion.calendar"].tap()
            let row = app.buttons["movieNight.calendar.event.\(nextNightID)"]
            reveal(row, in: app)
            row.tap()
        } else { tapClub("next-night", in: app) }
        let open = app.buttons["movieNight.completion.open"]
        reveal(open, in: app)
        XCTAssertTrue(open.isEnabled, open.label)
        open.tap()
        XCTAssertTrue(app.buttons["movieNight.completion.cancel"].waitForExistence(timeout: 5))
    }

    @MainActor
    func confirmCompletion(in app: XCUIApplication) {
        let button = app.buttons["movieNight.completion.confirm"]
        if app.launchArguments.contains("-shell-ui-night-viewport")
            || app.launchArguments.contains("-shell-ui-scroll-viewport") {
            checkNightFooter(button, in: app)
        } else {
            reveal(button, in: app)
        }
        XCTAssertTrue(button.isEnabled)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
    }

    @MainActor
    func waitForCompletion(in app: XCUIApplication) {
        XCTAssertTrue(app.buttons["movieNight.completion.confirm"].waitForNonExistence(timeout: 8))
        let saved = app.staticTexts["shell.fixture.completion.saved"]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        let predicate = NSPredicate(format: "label != %@", "none")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: saved)], timeout: 8), .completed)
        XCTAssertFalse(app.buttons["movieNight.completion.open"].exists)
        XCTAssertFalse(app.buttons["Dabei"].exists)
        XCTAssertFalse(app.buttons["Nein"].exists)
    }

    @MainActor
    func chooseMovie(_ id: String, matching query: String? = nil, in app: XCUIApplication) {
        let picker = app.buttons["movieNight.completion.pick-movie"]
        reveal(picker, in: app)
        picker.tap()
        if let query {
            // Narrow the live local list through the same field used by members.
            // The UUID below still decides which result can be selected.
            let search = app.textFields["movieNight.completion.search"]
            reveal(search, in: app)
            search.tap()
            search.typeText(query + "\n")
            XCTAssertEqual(search.value as? String, query)
        }
        let movie = app.buttons["movieNight.completion.choose.\(id)"]
        reveal(movie, in: app)
        movie.tap()
    }

    @MainActor
    func assertNoAutomaticWork(in app: XCUIApplication) {
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        waitLabel("shell.fixture.completion.ratings", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
