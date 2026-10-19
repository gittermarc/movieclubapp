import XCTest
import CoreGraphics

/// Uses the real movie split and refresh coordinator with isolated, manually gated reads.
class MovieLibraryNavigationUITestCase: AppShellRefreshUITestCase {
    let watchedID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    let backlogID = "5AD68207-8C90-4690-BD61-14A741EC5DCB"

    @MainActor
    func launchMovieLibrary() -> XCUIApplication {
        let app = launchRefresh(arguments: ["-shell-ui-start-narrow", "-shell-ui-movie-column-feedback"])
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        assertCollection(in: app)
        return app
    }

    @MainActor
    func assertCollection(in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        waitLabel("shell.fixture.moviePresentation", equals: "collection", in: app, file: file, line: line)
        let mode = app.segmentedControls["content.list.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 5), file: file, line: line)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: mode)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 5), .completed, file: file, line: line)
        XCTAssertEqual(app.buttons.matching(identifier: "content.context.group").count, 1, file: file, line: line)
        XCTAssertTrue(app.buttons["content.context.group"].isHittable, file: file, line: line)
        let back = app.buttons["shell.movies.back"]
        XCTAssertFalse(back.exists && back.isHittable, file: file, line: line)
    }

    @MainActor
    func openMovie(_ movieID: String, style: String, in app: XCUIApplication) {
        let identifier = style == "posterGrid" ? "rating.movie.grid.\(movieID)" : "content.movie.open.\(movieID)"
        let open = app.buttons[identifier]
        reveal(open, in: app)
        open.tap()
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.moviePresentation", equals: "detail", in: app)
        XCTAssertTrue(app.buttons["shell.movies.back"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["shell.movies.back"].isHittable)
    }

    @MainActor
    func pullMovies(in app: XCUIApplication) {
        let scroll = app.descendants(matching: .any).matching(identifier: "content.movies.scroll").firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        XCTAssertTrue(scroll.isHittable)
        scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
            .press(forDuration: 0.1, thenDragTo:
                scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
    }
}
