import XCTest

final class MovieNightEditUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testEmbeddedEditorPrefillsAndKeepsInputUntilExplicitDiscard() {
        let app = launchClub(scenario: "night-completion")
        app.buttons["shell.fixture.profile"].tap()
        openEdit(in: app)
        XCTAssertFalse(app.buttons["movieNight.edit.save"].isEnabled)
        let note = app.textFields["movieNight.edit.note"]
        let multilineNote = app.textViews["movieNight.edit.note"]
        let field = note.exists ? note : multilineNote
        reveal(field, in: app)
        field.tap()
        field.typeText(" Zusätzliche Eingabe")
        app.buttons["movieNight.edit.cancel"].tap()
        XCTAssertTrue(app.buttons["Weiter bearbeiten"].waitForExistence(timeout: 5))
        app.buttons["Weiter bearbeiten"].tap()
        XCTAssertTrue(app.buttons["movieNight.edit.save"].isEnabled)
        app.buttons["movieNight.edit.cancel"].tap()
        app.buttons["Eingaben verwerfen"].tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testCalendarEditorCanRemoveBothOptionalFieldsAndStillCompleteAndHandOffToRating() {
        let app = launchClub(scenario: "night-completion")
        app.buttons["shell.fixture.profile"].tap()
        app.buttons["shell.fixture.completion.calendar"].tap()
        let row = app.buttons["movieNight.calendar.event.\(nextNightID)"]
        reveal(row, in: app)
        row.tap()
        openEdit(in: app, opensDetails: false)
        let clearMovie = app.buttons["Filmauswahl entfernen"]
        reveal(clearMovie, in: app)
        clearMovie.tap()
        let clearNote = app.buttons["movieNight.edit.remove-note"]
        reveal(clearNote, in: app)
        clearNote.tap()
        let keeps = app.staticTexts["movieNight.edit.keeps-answers"]
        reveal(keeps, in: app)
        XCTAssertTrue(keeps.exists)
        let save = app.buttons["movieNight.edit.save"]
        XCTAssertTrue(save.isEnabled && save.frame.height >= 44)
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 8))
        let completion = app.buttons["movieNight.completion.open"]
        reveal(completion, in: app)
        completion.tap()
        chooseMovie(completionBacklogID, in: app)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        let rate = app.buttons["movieNight.completion.rate"]
        reveal(rate, in: app)
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        XCTAssertFalse(app.buttons["movieNight.edit.save"].exists)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testLargeTextAndNarrowPresentationKeepThePrimaryAndDiscardActionsReachable() {
        let app = launchAdaptiveClub(scenario: "night-completion", arguments: ["-club-home-large-text"])
        app.buttons["shell.fixture.profile"].tap()
        app.buttons["shell.fixture.resize.compact"].tap()
        openEdit(in: app)
        let choose = app.buttons["movieNight.edit.choose-movie"]
        reveal(choose, in: app)
        XCTAssertGreaterThanOrEqual(choose.frame.height, 44)
        choose.tap()
        let remove = app.buttons["Film entfernen / ohne Film"]
        reveal(remove, in: app)
        remove.tap()
        XCTAssertTrue(app.buttons["movieNight.edit.save"].isEnabled)
        app.buttons["movieNight.edit.cancel"].tap()
        app.buttons["Eingaben verwerfen"].tap()
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    private func openEdit(in app: XCUIApplication, opensDetails: Bool = true) {
        if opensDetails { tapClub("next-night", in: app) }
        let open = app.buttons["movieNight.edit.open"]
        reveal(open, in: app)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        XCTAssertTrue(app.buttons["movieNight.edit.cancel"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.edit.save").count, 1)
    }
}
