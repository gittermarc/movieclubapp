import XCTest

final class MovieWatchedDateUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testUnknownDateSurvivesCancelRatingPresentationAndReopening() {
        let app = launchDetails(extraArguments: ["-rating-ui-unknown-watched-date"])
        openDetail("Collection", in: app)
        let add = app.buttons["movie.detail.watched.addDate"]
        detailReveal(add, in: app)
        XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
        inspectionAction("capture", in: app)
        add.tap()
        let cancel = app.buttons["movie.detail.watched.editor.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
        inspectionAction("compare", in: app)
        assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
        let own = app.buttons["rating.editor.open"]
        detailReveal(own, in: app)
        own.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        detailReveal(add, in: app)
        XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        openDetail("Collection", in: app)
        detailReveal(add, in: app)
        XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
    }

    @MainActor
    func testExplicitSaveAndRemoveKeepDateUnknownAfterReopening() {
        let app = launchDetails(extraArguments: ["-rating-ui-unknown-watched-date", "-rating-ui-large-text"])
        openDetail("Collection", in: app)
        let add = app.buttons["movie.detail.watched.addDate"]
        detailReveal(add, in: app)
        add.tap()
        let save = app.buttons["movie.detail.watched.editor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5))
        let remove = app.buttons["movie.detail.watched.removeDate"]
        detailReveal(remove, in: app)
        XCTAssertTrue(app.staticTexts["movie.detail.watched.date"].exists)
        remove.tap()
        XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        openDetail("Collection", in: app)
        detailReveal(add, in: app)
        XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
    }

    @MainActor
    func testKnownDateSurvivesCancelledEditingAndLayoutChange() {
        let app = launchDetails()
        openDetail("Collection", in: app)
        let edit = app.buttons["movie.detail.watched.editDate"]
        detailReveal(edit, in: app)
        let original = app.staticTexts["movie.detail.watched.date"].value as? String
        XCTAssertNotNil(original)
        inspectionAction("capture", in: app)
        edit.tap()
        XCTAssertTrue(app.buttons["movie.detail.watched.editor.cancel"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        app.buttons["movie.detail.watched.editor.cancel"].tap()
        XCTAssertTrue(app.buttons["movie.detail.watched.editor.cancel"].waitForNonExistence(timeout: 5))
        detailReveal(edit, in: app)
        XCTAssertEqual(app.staticTexts["movie.detail.watched.date"].value as? String, original)
        inspectionAction("compare", in: app)
        assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
    }
}
