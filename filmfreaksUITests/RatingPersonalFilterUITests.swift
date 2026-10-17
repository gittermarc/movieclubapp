import XCTest

final class RatingPersonalFilterUITests: RatingPersonalFilterUITestCase {
    @MainActor
    func testOfflineAcceptedSaveRemovesSourceRowWhileEditorKeepsFeedbackAndMovie() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-pending-sync"])
        enableMissingFilter(in: app)
        assertVisibleCount(2, in: app)
        openDirect(in: app)
        enterComment("Offline ausdrücklich abgegeben.", in: app)
        save(in: app)
        assertLabel("Bewertung gespeichert – Synchronisierung ausstehend", identifier: "rating.flow.feedback", in: app)
        assertVisibleCount(1, in: app, sheet: true)
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Entwurf fortsetzen")
        assertComment("Offline ausdrücklich abgegeben.", in: app)
        closeFlow(in: app)
        assertVisibleCount(1, in: app)
        XCTAssertFalse(app.buttons["rating.movie.open.\(primaryMovieID)"].exists)
    }

    @MainActor
    func testUnsubmittedDraftRemainsMissingAndRestoresFromFilteredList() {
        let app = launchPersonalList()
        enableMissingFilter(in: app)
        openDirect(in: app)
        enterComment("Noch nicht abgegeben.", in: app)
        closeFlow(in: app)
        assertVisibleCount(2, in: app)
        openDirect(in: app, style: "compact")
        assertComment("Noch nicht abgegeben.", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        closeFlow(in: app)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        enableMissingFilter(in: app)
        assertVisibleCount(2, in: app)
        openDirect(in: app)
        assertComment("Noch nicht abgegeben.", in: app)
    }

    @MainActor
    func testLocalSaveFailureLeavesMovieMissingAndDraftEditable() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-local-failure"])
        enableMissingFilter(in: app)
        openDirect(in: app)
        enterComment("Der lokale Fehler darf keine Abgabe vortäuschen.", in: app)
        save(in: app)
        let feedback = app.staticTexts["rating.flow.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertTrue(feedback.label.hasPrefix("Bewertung konnte nicht gespeichert werden"))
        assertVisibleCount(2, in: app, sheet: true)
        assertComment("Der lokale Fehler darf keine Abgabe vortäuschen.", in: app)
        closeFlow(in: app)
        assertVisibleCount(2, in: app)
        XCTAssertTrue(app.buttons["rating.movie.open.\(primaryMovieID)"].exists)
    }

    @MainActor
    func testOfflineAcceptedDeletionMakesStoredContributionMissingImmediately() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-seeded-criteria", "-rating-ui-pending-sync"])
        enableMissingFilter(in: app)
        assertVisibleCount(1, in: app)
        XCTAssertFalse(app.buttons["rating.movie.open.\(primaryMovieID)"].exists)
        personalFixtureAction("deleteRating", in: app)
        assertVisibleCount(2, in: app)
        XCTAssertTrue(app.buttons["rating.movie.open.\(primaryMovieID)"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testProfileSwitchReprojectsUnchangedMoviesAndKeepsMissingFilter() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-seeded-criteria"])
        enableMissingFilter(in: app)
        assertVisibleCount(1, in: app)
        fixtureAction("member", in: app)
        assertVisibleCount(2, in: app)
        assertLabel("Meine Bewertung fehlt", identifier: "rating.fixture.personalFilter", in: app)
        openDirect(in: app)
        assertActiveMember("Zweites Testmitglied", in: app)
        assertComment("", in: app)
    }

    @MainActor
    func testMissingMemberShowsProductionSelectionStateInsteadOfMissingCollection() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-no-profile"])
        enableMissingFilter(in: app)
        assertVisibleCount(0, in: app)
        let choose = app.buttons["content.empty.selectMember"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5))
        choose.tap()
        chooseFixtureMember(firstMemberID, in: app)
        assertVisibleCount(2, in: app)
        assertLabel("Meine Bewertung fehlt", identifier: "rating.fixture.personalFilter", in: app)
    }
}
