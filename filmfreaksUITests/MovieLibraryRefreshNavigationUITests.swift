import XCTest

final class MovieLibraryRefreshNavigationUITests: MovieLibraryNavigationUITestCase {
    @MainActor
    func testNativeCollectionFeedbackIsNotReplayedAsDetailDuringRefreshOrTabChanges() {
        let app = launchMovieLibrary()
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        let search = app.textFields["In Gesehen suchen"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Lokaler")
        app.buttons["Abbrechen"].tap()
        openMovie(watchedID, style: "cards", in: app)

        // This controlled callback uses the same binding setter as SwiftUI. It is
        // deliberately separate from the explicit Back button, which clears selection.
        fixtureAction("movies.sidebar", in: app)
        assertCollection(in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        fixtureAction("refresh.hold", in: app)
        pullMovies(watchedID, style: "cards", in: app)
        waitLabel("shell.fixture.refresh.activeReads", equals: "1", in: app)
        waitLabel("shell.fixture.refresh.completedPullCount", equals: "0", in: app)
        assertCollection(in: app)

        for _ in 0..<3 {
            selectTab("Einstellungen", rawValue: "settings", in: app)
            selectTab("Filme", rawValue: "movies", in: app)
            assertCollection(in: app)
        }
        fixtureAction("refresh.release", in: app)
        waitLabel("shell.fixture.refresh.completedPullCount", equals: "1", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "2", in: app)
        assertCollection(in: app)
        XCTAssertEqual(search.value as? String, "Lokaler")
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
        waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        assertNoParallelReads(in: app)

        // Explicitly opening the already retained ID must still work immediately.
        openMovie(watchedID, style: "cards", in: app)
        app.buttons["shell.movies.back"].tap()
        assertCollection(in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
    }

    @MainActor
    func testExplicitBackAndPullToRefreshStayInBothListsAcrossAllThreeStyles() {
        let app = launchMovieLibrary()
        var completedPulls = 0
        for (mode, movieID) in [("Gesehen", watchedID), ("Backlog", backlogID)] {
            app.segmentedControls["content.list.mode"].buttons[mode].tap()
            for style in ["cards", "compactList", "posterGrid"] {
                app.buttons["content.controls.view"].tap()
                let option = app.buttons["content.view.\(style)"]
                XCTAssertTrue(option.waitForExistence(timeout: 5))
                option.tap()
                openMovie(movieID, style: style, in: app)
                app.buttons["shell.movies.back"].tap()
                assertCollection(in: app)
                waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
                fixtureAction("refresh.hold", in: app)
                pullMovies(movieID, style: style, in: app)
                waitLabel("shell.fixture.refresh.activeReads", equals: "1", in: app)
                waitLabel("shell.fixture.refresh.completedPullCount", equals: "\(completedPulls)", in: app)
                assertCollection(in: app)
                selectTab("Club", rawValue: "club", in: app)
                selectTab("Filme", rawValue: "movies", in: app)
                assertCollection(in: app)
                fixtureAction("refresh.release", in: app)
                completedPulls += 1
                waitLabel("shell.fixture.refresh.completedPullCount", equals: "\(completedPulls)", in: app)
                waitLabel("shell.fixture.refresh.completedCount", equals: "\(completedPulls + 1)", in: app)
                assertCollection(in: app)
                XCTAssertTrue(app.segmentedControls["content.list.mode"].buttons[mode].isSelected)
                waitLabel("shell.fixture.moviePathCount", equals: "0", in: app)
                assertNoParallelReads(in: app)
            }
        }
    }
}
