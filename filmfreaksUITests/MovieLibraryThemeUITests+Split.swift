import XCTest
import UIKit

extension MovieLibraryThemeUITests {
    @MainActor
    func testThemedSplitRetainsSelectionAndQueryAcrossWidthChanges() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchShell(arguments: ["-shell-ui-library-display", "regular"])
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900,
                      "Der Spaltenwechsel erfordert mindestens 900 pt Fensterbreite auf dem iPad.")
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        expectTheme("redCarpet", in: app)
        let filter = app.textFields["content.list.search"]
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        filter.tap()
        filter.typeText("Lokaler")
        let cancel = app.buttons["content.list.search.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
        let link = app.buttons["content.movie.open.\(watchedID)"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        XCTAssertTrue(link.isHittable)
        link.tap()
        waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)

        for style in ["driveIn", "redCarpet"] {
            toggleTheme(to: style, in: app)
            waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
            for layout in ["compact", "twoColumns"] {
                app.buttons["shell.fixture.library.width"].tap()
                waitLabel("shell.movies.layout", equals: layout, in: app)
                waitLabel("shell.fixture.selectedMovieID", equals: watchedID, in: app)
                waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
                waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
                waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
                expectTheme(style, in: app)
            }
            expectValue("Lokaler", of: filter)
            waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
            XCTAssertTrue(link.waitForExistence(timeout: 5))
            XCTAssertTrue(link.isSelected)
            captureLibrary(style, "iPad-Split", in: app)
        }
    }
}
