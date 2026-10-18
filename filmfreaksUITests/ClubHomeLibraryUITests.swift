import XCTest

final class ClubHomeLibraryUITests: ClubHomeUITestCase {
    @MainActor
    func testMissingRatingsResetsWatchedQueryPersonAndDetailWhileKeepingBacklogSortAndView() {
        let app = launchClub()
        selectTab("Filme", rawValue: "movies", in: app)
        let watchedSearch = app.textFields["In Gesehen suchen"]
        XCTAssertTrue(watchedSearch.waitForExistence(timeout: 5))
        watchedSearch.tap()
        watchedSearch.typeText("Gemeinsam")
        app.buttons["Abbrechen"].tap()
        app.buttons["content.controls.view"].tap()
        app.buttons["content.view.compactList"].tap()
        app.buttons["content.controls.filterSort"].tap()
        app.buttons["content.sort.titleZA"].tap()
        app.buttons["content.controls.filterSort"].tap()
        app.buttons["content.filter.person"].tap()
        app.buttons["content.filter.person.F9A2A089-FDBB-4324-8B25-C2A3747D078A"].tap()
        XCTAssertTrue(app.buttons["content.filter.clear.person"].waitForExistence(timeout: 5))
        app.segmentedControls["content.list.mode"].buttons["Backlog"].tap()
        let backlogSearch = app.textFields["In Backlog suchen"]
        backlogSearch.tap()
        backlogSearch.typeText("Backlog")
        app.buttons["Abbrechen"].tap()
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        selectTab("Club", rawValue: "club", in: app)

        tapClub("missing-ratings", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "0", in: app)
        waitLabel("content.list.resultCount", equals: "3 von 7 Filmen", in: app)
        XCTAssertTrue(app.segmentedControls["content.list.mode"].buttons["Gesehen"].isSelected)
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].exists)
        XCTAssertFalse(app.buttons["content.filter.clear.person"].exists)
        XCTAssertFalse(app.buttons["content.filter.clear.search"].exists)
        let cleared = XCTNSPredicateExpectation(predicate:
            NSPredicate(format: "value == %@ OR value == %@", "", "In Gesehen suchen"), object: watchedSearch)
        XCTAssertEqual(XCTWaiter.wait(for: [cleared], timeout: 5), .completed)
        XCTAssertEqual(app.buttons["content.controls.view"].value as? String, "Liste (kompakt)")
        app.buttons["content.controls.filterSort"].tap()
        XCTAssertEqual(app.buttons["content.sort.titleZA"].value as? String, "Ausgewählt")
        app.buttons["content.sort.titleZA"].tap()
        app.segmentedControls["content.list.mode"].buttons["Backlog"].tap()
        XCTAssertEqual(backlogSearch.value as? String, "Backlog")
    }
}
