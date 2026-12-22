import XCTest

final class RatingDirectEntryUITests: RatingFlowUITestCase {
    @MainActor
    func testDetailsAndCompactRatingIconsKeepTheEditingLabel() {
        let app = launchFixture(extraArguments: ["-rating-ui-seeded-criteria"])
        for style in ["cards", "compact"] {
            app.buttons["rating.fixture.style.\(style)"].tap()
            let action = app.buttons["rating.movie.open.\(primaryMovieID)"]
            XCTAssertTrue(action.waitForExistence(timeout: 5))
            XCTAssertEqual(action.label, "Bewertung bearbeiten: Entwurf fortsetzen")
            XCTAssertEqual(action.frame.width, 44, accuracy: 1)
            XCTAssertEqual(action.frame.height, 44, accuracy: 1)
            action.tap()
            XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
            assertComment("Bereits gespeichert.", in: app)
            closeFlow(in: app)
            assertNoDetailSideEffects(in: app)
        }
    }

    @MainActor
    func testCardDirectEntryDoesNotOpenDetailOrSetWatchedDate() {
        let app = launchFixture()
        openDirect(in: app)
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Entwurf fortsetzen")
        enterComment("Direkt aus der Karte.", in: app)
        closeFlow(in: app)
        assertNoDetailSideEffects(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
    }

    @MainActor
    func testCompactActionOpensSameDraftSavedFromCard() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Erster Absatz.\n\nFortsetzung in der kompakten Liste.", in: app)
        closeFlow(in: app)
        openDirect(in: app, style: "compact")
        assertComment("Erster Absatz.\n\nFortsetzung in der kompakten Liste.", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        closeFlow(in: app)
        assertNoDetailSideEffects(in: app)
    }

    @MainActor
    func testPosterContextMenuOpensCommonEditorAndRestoresAfterRelaunch() {
        let app = launchFixture()
        openDirect(in: app, style: "grid")
        enterComment("Entwurf vom Poster.", in: app)
        closeFlow(in: app)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        openDirect(in: app, style: "grid")
        assertComment("Entwurf vom Poster.", in: app)
        closeFlow(in: app)
        assertNoDetailSideEffects(in: app)
    }

    @MainActor
    func testLeadingSwipeOpensRatingWithoutNavigatingToDetail() {
        let app = launchFixture()
        let row = app.cells.containing(.button, identifier: "rating.movie.open.\(primaryMovieID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeRight()
        let rate = app.buttons["rating.movie.swipe.\(primaryMovieID)"]
        XCTAssertTrue(rate.waitForExistence(timeout: 3))
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        assertNoDetailSideEffects(in: app)
    }

    @MainActor
    func testSortAndRefreshPreserveMovieIdentityForSave() {
        let app = launchFixture()
        fixtureAction("sort", in: app)
        fixtureAction("refresh", in: app)
        openDirect(in: app, style: "compact")
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Entwurf nach Refresh")
        enterComment("Bewertung für den aktualisierten ersten Film.", in: app)
        save(in: app)
        XCTAssertTrue(app.staticTexts["rating.flow.feedback"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.feedback"].label, "Bewertung gespeichert")
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 1")
        XCTAssertEqual(app.staticTexts["rating.fixture.secondRatingCount"].label, "Zweiter Film: 0 Bewertungen")
        assertNoDetailSideEffects(in: app)
    }

    @MainActor
    func testFilteredSourceRowDoesNotDestroyEditorSaveCleanupOrFeedback() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Bleibt offen, obwohl die Ausgangszeile verschwindet.", in: app)
        fixtureAction("filter", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        assertComment("Bleibt offen, obwohl die Ausgangszeile verschwindet.", in: app)
        save(in: app)
        XCTAssertTrue(app.staticTexts["rating.flow.feedback"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.feedback"].label, "Bewertung gespeichert")
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.visibleCount"].label, "Sichtbare Filme: 1")
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 1")
        fixtureAction("filter", in: app)
        openDirect(in: app)
        assertComment("Bleibt offen, obwohl die Ausgangszeile verschwindet.", in: app)
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
    }

    @MainActor
    func testRemovedMovieShowsUnavailableWithoutRecreatingIt() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Entwurf bleibt bei entferntem Film erhalten.", in: app)
        fixtureAction("remove", in: app)
        XCTAssertTrue(app.staticTexts["Film nicht mehr verfügbar"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.visibleCount"].label, "Sichtbare Filme: 1")
        XCTAssertFalse(app.buttons["rating.movie.open.\(primaryMovieID)"].exists)
    }
}
