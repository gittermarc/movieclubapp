import XCTest

final class SearchResultDetailHierarchyUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testSearchPreservesAddMembershipAndDoesNotOfferRatingForUnaddedMovie() {
        let app = launchDetails()
        openDetail("Search", in: app)
        XCTAssertEqual(app.scrollViews.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", "Filmgeschichten")).count, 1)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        let watched = app.buttons["search.detail.add.watched"]
        detailReveal(watched, in: app)
        watched.tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.watchedCount"].label, "Gesehen: 3")
        openDetail("Search", in: app)
        let membership = app.staticTexts["search.detail.membership"]
        detailReveal(membership, in: app)
        XCTAssertTrue(membership.label.contains("Gesehen"))
        XCTAssertFalse(app.buttons["search.detail.add.watched"].isEnabled)
        XCTAssertFalse(app.buttons["search.detail.add.backlog"].isEnabled)
    }

    @MainActor
    func testSearchPersonTrailerProviderAndCountryUseTheirActualRoutesOffline() {
        let app = launchDetails()
        openDetail("Search", in: app)
        let cast = app.buttons["movie.detail.disclosure.cast"]
        detailReveal(cast, in: app)
        cast.tap()
        let person = app.buttons["movie.detail.person.910100"]
        detailReveal(person, in: app)
        person.tap()
        let personDestination = app.descendants(matching: .any).matching(identifier: "movie.detail.fixture.personDestination").firstMatch
        XCTAssertTrue(personDestination.waitForExistence(timeout: 5))
        XCTAssertTrue(personDestination.label.contains("910100"))
        XCTAssertTrue(personDestination.label.contains("Die Restauratorin"))
        closeExternalDestination(in: app)
        let trailer = app.buttons["movie.detail.trailer.open"]
        detailReveal(trailer, in: app)
        trailer.tap()
        let trailerDestination = app.descendants(matching: .any).matching(identifier: "movie.detail.fixture.trailerDestination").firstMatch
        XCTAssertTrue(trailerDestination.waitForExistence(timeout: 5))
        XCTAssertTrue(trailerDestination.label.contains("fixture-trailer"))
        closeExternalDestination(in: app)
        let country = app.buttons["search.detail.providers.country"]
        detailReveal(country, in: app)
        country.tap()
        XCTAssertTrue(app.navigationBars["Streaming-Land"].waitForExistence(timeout: 5))
        app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Automatisch")).firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Streaming-Land"].waitForNonExistence(timeout: 5))
        let providerLink = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Mehr Infos")).firstMatch
        detailReveal(providerLink, in: app)
        providerLink.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.openedURL"].label, "https://example.invalid/streaming")
    }

    @MainActor
    func testSearchDisclosuresDoNotChangeCollectionRatingsOrDrafts() {
        let app = launchDetails(extraArguments: ["-rating-ui-seeded-criteria", "-rating-ui-large-text", "-rating-ui-narrow-screen"])
        openDetail("Search", in: app)
        inspectionAction("capture", in: app)
        for id in ["search.detail.overview.toggle", "movie.detail.disclosure.facts", "movie.detail.disclosure.cast", "movie.detail.disclosure.keywords"] {
            let disclosure = app.buttons[id]
            detailReveal(disclosure, in: app)
            disclosure.tap()
        }
        inspectionAction("compare", in: app)
        assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
        let add = app.buttons["search.detail.add.watched"]
        detailReveal(add, in: app)
        XCTAssertTrue(add.isHittable)
        attachScreenshot("Suche-320-grosse-Schrift-Aktionen", in: app)
    }
}
