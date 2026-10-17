import XCTest

final class CompactMovieListsUITests: CompactMovieListsUITestCase {
    @MainActor
    func testFilterMenuResultCountAndIndependentResetsUseActualVisibleResults() {
        let app = launchCompactLists(extraArguments: ["-rating-ui-group-review"])
        assertResultCount("2 Filme", in: app)
        choosePerson(secondMemberID, in: app)
        assertResultCount("1 von 2 Filmen", in: app)
        chooseListAction("content.filter.missingOwnRating", in: app)
        assertResultCount("1 von 2 Filmen", in: app)
        app.buttons["content.filter.clear.person"].tap()
        assertResultCount("2 von 2 Filmen", in: app)
        search("Zweiter", in: app)
        assertResultCount("1 von 2 Filmen", in: app)
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].exists)
        app.buttons["content.filter.clear.search"].tap()
        assertResultCount("2 von 2 Filmen", in: app)
        app.buttons["content.filter.clear.personal"].tap()
        assertResultCount("2 Filme", in: app)
    }

    @MainActor
    func testWatchedAndBacklogRememberIndependentSortAndExposeHonestOptions() {
        let app = launchCompactLists()
        assertFirstMovie(secondMovieID, in: app)
        chooseListAction("content.sort.titleAZ", in: app)
        assertFirstMovie(primaryMovieID, in: app)
        chooseMode("Backlog", in: app)
        assertFirstMovie(secondBacklogMovieID, in: app)
        app.buttons["content.controls.filterSort"].tap()
        XCTAssertTrue(app.buttons["content.sort.addedNewest"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["content.sort.yearOldest"].exists)
        XCTAssertFalse(app.buttons["content.sort.dateNewest"].exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "content.filter.missingOwnRating").firstMatch.exists)
        app.buttons["content.sort.addedOldest"].tap()
        assertFirstMovie(backlogMovieID, in: app)
        chooseMode("Gesehen", in: app)
        assertFirstMovie(primaryMovieID, in: app)
        chooseMode("Backlog", in: app)
        assertFirstMovie(backlogMovieID, in: app)
    }

    @MainActor
    func testRatingAndFilmNavigationRemainSeparateAcrossAllPresentations() {
        let app = launchCompactLists(extraArguments: ["-rating-ui-seeded-criteria"])
        for style in ["cards", "compactList", "posterGrid"] {
            chooseView(style, in: app)
            if style == "posterGrid" {
                let poster = app.buttons["rating.movie.grid.\(primaryMovieID)"]
                reveal(poster, in: app)
                XCTAssertTrue(poster.label.contains("2026"))
                XCTAssertTrue(poster.label.contains("Von mir bewertet"))
                poster.press(forDuration: 1)
            }
            let rate = app.buttons["rating.movie.open.\(primaryMovieID)"]
            reveal(rate, in: app)
            rate.tap()
            XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["rating.editor.open"].exists)
            closeFlow(in: app)
            let link = app.buttons[style == "posterGrid" ? "rating.movie.grid.\(primaryMovieID)" : "content.movie.open.\(primaryMovieID)"]
            reveal(link, in: app)
            link.tap()
            XCTAssertTrue(app.buttons["rating.editor.open"].waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["rating.editor.close"].exists)
            returnFromMovie(in: app)
        }
    }

    @MainActor
    func testDeleteConfirmationAfterSearchAndResortDeletesOnlyStableMovieID() {
        let app = launchCompactLists()
        chooseView("compactList", in: app)
        chooseListAction("content.sort.titleZA", in: app)
        search("Entwurf", in: app)
        assertResultCount("1 von 2 Filmen", in: app)
        requestListDelete(primaryMovieID, in: app)
        XCTAssertTrue(app.alerts.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Entwurf fortsetzen")).firstMatch.exists)
        app.alerts.buttons["Abbrechen"].tap()
        assertResultCount("1 von 2 Filmen", in: app)
        requestListDelete(primaryMovieID, in: app)
        app.alerts.buttons["Löschen"].tap()
        assertResultCount("0 von 1 Filmen", in: app)
        app.buttons["content.filter.clear.search"].tap()
        assertResultCount("1 Film", in: app)
        XCTAssertTrue(app.buttons["content.movie.open.\(secondMovieID)"].exists)
        XCTAssertFalse(app.buttons["content.movie.open.\(primaryMovieID)"].exists)
    }
}
