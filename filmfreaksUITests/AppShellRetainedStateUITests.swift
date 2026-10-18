import XCTest

final class AppShellRetainedStateUITests: AppShellUITestCase {
    @MainActor
    func testLibraryKeepsBothQueriesModeViewAndPersonalFilterAcrossTabChanges() {
        let app = launchShell()
        selectTab("Filme", rawValue: "movies", in: app)
        fixtureAction("missing", in: app)
        waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
        let watchedSearch = app.textFields["In Gesehen suchen"]
        XCTAssertTrue(watchedSearch.waitForExistence(timeout: 5))
        watchedSearch.tap()
        watchedSearch.typeText("Lokaler")
        app.buttons["Abbrechen"].tap()
        app.buttons["content.controls.view"].tap()
        app.buttons["content.view.compactList"].tap()
        app.buttons["content.controls.filterSort"].tap()
        app.buttons["content.sort.titleZA"].tap()
        app.segmentedControls["content.list.mode"].buttons["Backlog"].tap()
        let backlogSearch = app.textFields["In Backlog suchen"]
        XCTAssertTrue(backlogSearch.waitForExistence(timeout: 5))
        backlogSearch.tap()
        backlogSearch.typeText("Backlog")
        app.buttons["Abbrechen"].tap()
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        XCTAssertEqual(backlogSearch.value as? String, "Backlog")
        XCTAssertTrue(app.segmentedControls["content.list.mode"].buttons["Backlog"].isSelected)
        XCTAssertEqual(app.buttons["content.controls.view"].value as? String, "Liste (kompakt)")
        app.segmentedControls["content.list.mode"].buttons["Gesehen"].tap()
        XCTAssertEqual(watchedSearch.value as? String, "Lokaler")
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].exists)
        app.buttons["content.controls.filterSort"].tap()
        XCTAssertTrue(app.buttons["content.sort.titleZA"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["content.sort.titleZA"].value as? String, "Ausgewählt")
    }

    @MainActor
    func testProfileChangeReprojectsMissingOwnRatingsAndGroupABAResetsDiscoveryQuery() {
        let app = launchShell()
        fixtureAction("missing", in: app)
        waitLabel("content.list.resultCount", equals: "1 von 2 Filmen", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        waitLabel("content.list.resultCount", equals: "2 von 2 Filmen", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        let search = app.textFields["Filmtitel suchen…"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Alter Gruppentext\n")
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        let cleared = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@ OR value == %@", "", "Filmtitel suchen…"), object: search)
        XCTAssertEqual(XCTWaiter.wait(for: [cleared], timeout: 5), .completed)
        waitLabel("shell.fixture.selectedTab", equals: "discover", in: app)
    }

    @MainActor
    func testStatisticsRangeSurvivesOrdinaryTabAndGroupChanges() {
        let app = launchShell()
        selectTab("Statistik", rawValue: "stats", in: app)
        let range = app.buttons["stats.range.last30"]
        XCTAssertTrue(range.waitForExistence(timeout: 5))
        range.tap()
        XCTAssertEqual(range.value as? String, "Ausgewählt")
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        XCTAssertEqual(range.value as? String, "Ausgewählt")
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        XCTAssertEqual(range.value as? String, "Ausgewählt")
    }
}
