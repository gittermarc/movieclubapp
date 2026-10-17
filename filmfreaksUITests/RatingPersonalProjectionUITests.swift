import XCTest
import CoreGraphics

final class RatingPersonalProjectionUITests: RatingPersonalFilterUITestCase {
    @MainActor
    func testSearchAndPersonFilterCombineAndResetOnlySelectedRestriction() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-group-review"])
        enableMissingFilter(in: app)
        assertVisibleCount(2, in: app)
        personalFixtureAction("personFilter", in: app)
        assertVisibleCount(1, in: app)
        let search = app.textFields["rating.fixture.search"]
        search.tap()
        search.typeText("Zweiter\n")
        assertVisibleCount(0, in: app)
        let clearSearch = app.buttons["content.empty.clearSearch"]
        XCTAssertTrue(clearSearch.waitForExistence(timeout: 5))
        clearSearch.tap()
        assertVisibleCount(1, in: app)
        XCTAssertTrue(app.buttons["content.filter.clear.person"].exists)
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].exists)
        XCTAssertFalse(app.buttons["content.filter.clear.search"].exists)
        app.buttons["content.filter.clear.person"].tap()
        assertVisibleCount(2, in: app)
        assertLabel("Meine Bewertung fehlt", identifier: "rating.fixture.personalFilter", in: app)
    }

    @MainActor
    func testPersonalFilterRestsInBacklogAndGroupSwitchResetsIt() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-seeded-criteria"])
        enableMissingFilter(in: app)
        assertVisibleCount(1, in: app)
        personalFixtureAction("backlog", in: app)
        assertLabel("Backlog", identifier: "rating.fixture.activeList", in: app)
        assertVisibleCount(1, in: app)
        app.buttons["content.controls.filterSort"].tap()
        XCTAssertTrue(app.buttons["content.sort.addedNewest"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "content.filter.missingOwnRating").firstMatch.exists)
        app.buttons["content.sort.titleAZ"].tap()
        XCTAssertFalse(app.buttons["content.filter.clear.personal"].exists)
        personalFixtureAction("backlog", in: app)
        assertLabel("Gesehen", identifier: "rating.fixture.activeList", in: app)
        assertVisibleCount(1, in: app)
        assertLabel("Meine Bewertung fehlt", identifier: "rating.fixture.personalFilter", in: app)
        fixtureAction("group", in: app)
        assertLabel("Alle", identifier: "rating.fixture.personalFilter", in: app)
        assertVisibleCount(2, in: app)
    }

    @MainActor
    func testSavedContributionStatusAgreesAcrossCardCompactAndPosterPresentations() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-seeded-criteria"])
        assertVisibleCount(2, in: app)
        assertPrimaryListStatus("Von mir bewertet", in: app)
        app.buttons["rating.fixture.style.compact"].tap()
        assertPrimaryListStatus("Von mir bewertet", in: app)
        app.buttons["rating.fixture.style.grid"].tap()
        let poster = app.buttons["rating.movie.grid.\(primaryMovieID)"]
        XCTAssertTrue(poster.waitForExistence(timeout: 5))
        XCTAssertTrue(poster.label.contains("Von mir bewertet"))
        fixtureAction("member", in: app)
        let missing = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", "Meine Bewertung fehlt"), object: poster
        )
        XCTAssertEqual(XCTWaiter.wait(for: [missing], timeout: 5), .completed)
    }

    @MainActor
    func testEditingSavedContributionDraftDoesNotMakeItMissing() {
        let app = launchPersonalList(extraArguments: ["-rating-ui-seeded-criteria"])
        openDirect(in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        comment.typeText(" Noch nicht gespeicherte Ergänzung.")
        closeFlow(in: app)
        enableMissingFilter(in: app)
        assertVisibleCount(1, in: app)
        XCTAssertFalse(app.buttons["rating.movie.open.\(primaryMovieID)"].exists)
        app.buttons["content.filter.clear.personal"].tap()
        assertVisibleCount(2, in: app)
        openDirect(in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        assertComment("Bereits gespeichert. Noch nicht gespeicherte Ergänzung.", in: app)
    }
}
