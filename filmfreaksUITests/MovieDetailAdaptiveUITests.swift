import XCTest

final class MovieDetailAdaptiveUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testLongTitleAndLargeTextKeepRatingAndMetadataActionsReachableAtNarrowWidth() {
        let app = launchDetails(extraArguments: ["-rating-ui-long-title", "-rating-ui-large-text", "-rating-ui-narrow-screen"])
        openDetail("Collection", in: app)
        let title = app.staticTexts["movie.metadata.hero.title"]
        XCTAssertEqual(title.label, longMovieTitle)
        XCTAssertLessThanOrEqual(title.frame.width, 320)
        attachScreenshot("Sammlung-320-grosse-Schrift-Filmkopf", in: app)
        for id in ["rating.editor.open", "rating.group.open", "movie.detail.overview.toggle", "movie.detail.providers.country", "movie.detail.trailer.open"] {
            detailReveal(app.buttons[id], in: app)
        }
        let own = app.buttons["rating.editor.open"]
        detailReveal(own, in: app)
        own.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        enterComment("Auch mit großer Schrift erreichbar.", in: app)
        XCTAssertTrue(app.buttons["rating.editor.save"].isHittable)
        attachScreenshot("Sammlung-320-Bewertung-Tastatur", in: app)
        closeFlow(in: app)
    }

    @MainActor
    func testCollectionAndSearchKeepActionsAfterOrientationChange() {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchDetails(extraArguments: ["-rating-ui-long-title"])
        openDetail("Collection", in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertEqual(app.staticTexts["movie.metadata.hero.title"].label, longMovieTitle)
        let own = app.buttons["rating.editor.open"]
        detailReveal(own, in: app)
        own.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        attachScreenshot("Sammlung-Querformat", in: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        openDetail("Search", in: app)
        let add = app.buttons["search.detail.add.backlog"]
        detailReveal(add, in: app)
        XCTAssertTrue(add.isEnabled)
        attachScreenshot("Suche-Querformat", in: app)
        XCUIDevice.shared.orientation = .portrait
        detailReveal(add, in: app)
        XCTAssertTrue(add.isHittable)
        attachScreenshot("Suche-Hochformat", in: app)
    }

    @MainActor
    func testMissingImagesAndMetadataKeepReadableTitleAndAddActions() {
        let app = launchDetails(extraArguments: ["-rating-ui-missing-metadata", "-rating-ui-long-title", "-rating-ui-narrow-screen"])
        openDetail("Search", in: app)
        XCTAssertEqual(app.staticTexts["movie.metadata.hero.title"].label, longMovieTitle)
        XCTAssertFalse(app.staticTexts["movie.metadata.hero.rating.TMDb"].exists)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        let watched = app.buttons["search.detail.add.watched"]
        let backlog = app.buttons["search.detail.add.backlog"]
        detailReveal(watched, in: app)
        XCTAssertTrue(watched.isEnabled)
        detailReveal(backlog, in: app)
        XCTAssertTrue(backlog.isEnabled)
        attachScreenshot("Suche-ohne-Bilder-Metadaten-320", in: app)
        backlog.tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.backlogCount"].label, "Backlog: 2")
    }
}
