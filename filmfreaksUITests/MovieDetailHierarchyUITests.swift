import XCTest
import CoreGraphics

final class MovieDetailHierarchyUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testRatingActionsAreAtFilmHeadAndFullReviewKeepsItsNavigation() {
        let app = launchDetails(extraArguments: ["-rating-ui-group-review", "-rating-ui-reduce-motion", "-rating-ui-reduce-transparency"])
        openDetail("Collection", in: app)
        let own = app.buttons["rating.editor.open"]
        let group = app.buttons["rating.group.open"]
        XCTAssertTrue(own.isHittable)
        XCTAssertTrue(group.isHittable)
        XCTAssertEqual(app.scrollViews.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", "Filmgeschichten")).count, 1)
        own.tap()
        XCTAssertTrue(app.textViews["rating.editor.comment"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        group.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        let reader = app.buttons["Ganze Rezension von Zweites Testmitglied lesen"]
        reveal(reader, in: app)
        reader.tap()
        XCTAssertTrue(app.navigationBars["Rezension"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        let fullText = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Letzter Absatz der vollständigen Rezension.")).firstMatch
        XCTAssertTrue(fullText.exists)
        attachScreenshot("Rezension-Bewegung-und-Transparenz-reduziert", in: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        showArea("own", in: app)
        XCTAssertTrue(app.buttons["rating.editor.save"].exists)
        closeFlow(in: app)
    }

    @MainActor
    func testDisclosuresPreserveMoviesRatingsAndAnExistingDraft() {
        let app = launchDetails(extraArguments: ["-rating-ui-seeded-criteria"])
        openDetail("Collection", in: app)
        app.buttons["rating.editor.open"].tap()
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        comment.typeText(" Noch nicht abgegebene Fortsetzung.")
        closeFlow(in: app)
        inspectionAction("capture", in: app)
        assertInspection("Ausgangszustand gesichert", in: app)
        for identifier in ["movie.detail.overview.toggle", "movie.detail.disclosure.facts", "movie.detail.disclosure.cast", "movie.detail.disclosure.keywords"] {
            let disclosure = app.buttons[identifier]
            detailReveal(disclosure, in: app)
            disclosure.tap()
            detailReveal(disclosure, in: app)
            disclosure.tap()
        }
        inspectionAction("compare", in: app)
        assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
        let own = app.buttons["rating.editor.open"]
        detailReveal(own, in: app)
        own.tap()
        assertComment("Bereits gespeichert. Noch nicht abgegebene Fortsetzung.", in: app)
        closeFlow(in: app)
    }

    @MainActor
    func testBacklogKeepsRatingLockedPersonalFieldsAndMarkWatchedAction() {
        let app = launchDetails()
        openDetail("Backlog", in: app)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        let suggestedBy = app.buttons["movie.detail.watched.suggestedBy"]
        detailReveal(suggestedBy, in: app)
        suggestedBy.tap()
        app.buttons["Offline-Testmitglied"].tap()
        let markWatched = app.buttons["movie.detail.watched.markWatched"]
        detailReveal(markWatched, in: app)
        markWatched.tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.watchedCount"].label, "Gesehen: 3")
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.backlogCount"].label, "Backlog: 0")
        openDetail("Collection", in: app)
        detailReveal(app.descendants(matching: .any).matching(identifier: "movie.detail.watched.date").firstMatch, in: app)
        detailReveal(app.buttons["movie.detail.watched.location"], in: app)
        app.buttons["movie.detail.watched.location"].tap()
        XCTAssertTrue(app.buttons["Kino"].waitForExistence(timeout: 3))
        app.buttons["Kino"].tap()
        XCTAssertTrue(app.buttons["movie.detail.watched.location"].label.contains("Kino"))
    }

    @MainActor
    func testLoadingAndFailureDoNotBlockRatingActionOrShowOverlappingControls() {
        let app = launchDetails(extraArguments: ["-rating-ui-hold-metadata", "-rating-ui-metadata-failure"])
        openDetail("Collection", in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "movie.detail.metadata.loading").firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["rating.editor.open"].isHittable)
        app.buttons["rating.editor.open"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        inspectionAction("releaseMetadata", in: app)
        let error = app.descendants(matching: .any).matching(identifier: "movie.detail.metadata.error").firstMatch
        detailReveal(error, in: app)
        XCTAssertTrue(error.label.contains("Fehler beim Laden der Filmdetails."))
        let own = app.buttons["rating.editor.open"]
        detailReveal(own, in: app)
        own.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
    }
}
