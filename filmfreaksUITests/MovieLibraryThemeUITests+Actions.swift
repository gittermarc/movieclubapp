import XCTest

extension MovieLibraryThemeUITests {
    @MainActor
    func testSearchStaysMountedThroughAnEmptyResultAndThemeSwitch() {
        let app = launchLibraryScene()
        let search = app.textFields["content.list.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("KeineTrefferHier")
        waitLabel("content.list.resultCount", equals: "0 von 2 Filmen", in: app)
        let clear = app.buttons["content.list.search.clear"]
        let cancel = app.buttons["content.list.search.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        toggleTheme(to: "driveIn", in: app)
        expectValue("KeineTrefferHier", of: search)
        XCTAssertTrue(clear.isHittable && cancel.isHittable)
        clear.tap()
        waitLabel("content.list.resultCount", equals: "2 Filme", in: app)
        // Continue typing without tapping the field a second time.
        search.typeText("Lokaler")
        waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
        expectValue("Lokaler", of: search)
        XCTAssertTrue(app.buttons["content.movie.open.\(watchedID)"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testRatingActionAndDetailStaySeparateWithActiveSortAndFilter() {
        let app = launchLibraryScene()
        waitLabel("content.list.resultCount", equals: "2 Filme", in: app)
        chooseLibraryOption("content.sort.titleAZ", menu: "filterSort", label: "Titel A–Z", in: app)
        let sort = app.buttons["content.controls.filterSort"]
        expectValue("Ausgewählt: Titel A–Z", of: sort)
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "content.movie.open.")).firstMatch
        expectLabel("Am Hafen", on: first)
        expectLabel("Von mir bewertet", on: first)
        app.buttons["shell.fixture.library.ratings"].tap()
        expectLabel("von 10", on: first, present: false)
        expectLabel("Von mir bewertet", on: first)
        app.buttons["shell.fixture.library.ratings"].tap()
        expectLabel("Gruppendurchschnitt aus den Kriterien", on: first)
        app.buttons["shell.fixture.library.source"].tap()
        expectLabel("Gruppendurchschnitt aus dem Fazit", on: first)

        chooseLibraryOption("content.filter.missingOwnRating", menu: "filterSort",
                            label: "Meine Bewertung fehlt", in: app)
        let link = app.buttons["content.movie.open.\(watchedID)"]
        let action = app.buttons["rating.movie.open.\(watchedID)"]
        for style in ["redCarpet", "driveIn"] {
            if style == "driveIn" { toggleTheme(to: style, in: app) }
            waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
            expectValue("Ausgewählt: Titel A–Z", of: sort)
            expectLabel("Gruppendurchschnitt aus den Kriterien, da kein Fazit vergeben ist", on: link)
            expectLabel("Meine Bewertung fehlt", on: link)
            expectLabel("Jetzt bewerten", on: action)
            XCTAssertTrue(link.isHittable && action.isHittable)
            XCTAssertFalse(link.frame.intersects(action.frame))
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
            XCTAssertGreaterThanOrEqual(action.frame.width, 44)
            XCTAssertLessThanOrEqual(action.frame.width, 45)
            XCTAssertLessThanOrEqual(action.frame.height, 45)
            if style == "driveIn" {
                let row = app.cells.containing(.button, identifier: "rating.movie.open.\(watchedID)").firstMatch
                XCTAssertTrue(row.waitForExistence(timeout: 5))
                row.swipeRight()
                let swipe = app.buttons["rating.movie.swipe.\(watchedID)"]
                XCTAssertTrue(swipe.waitForExistence(timeout: 5))
                swipe.tap()
            } else {
                action.tap()
            }
            let close = app.buttons["rating.editor.close"]
            XCTAssertTrue(close.waitForExistence(timeout: 8))
            waitLabel("rating.flow.movieTitle", equals: "Lokaler Film", in: app)
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 8))
            assertCollection(in: app)
            waitLabel("shell.fixture.detailPeakCount", equals: "0", in: app)
            waitLabel("shell.fixture.submittedRatingCount", equals: "1", in: app)
        }

        openMovie(watchedID, style: "cards", in: app)
        toggleTheme(to: "redCarpet", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        app.buttons["shell.movies.back"].tap()
        assertCollection(in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
        waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].waitForExistence(timeout: 5))
        expectValue("Ausgewählt: Titel A–Z", of: sort)
        expectLabel("Lokaler Film", on: link)
    }
}
