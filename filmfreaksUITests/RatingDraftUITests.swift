import XCTest
import CoreGraphics

final class RatingDraftUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// The fixture runs the real editor with a separate local JSON directory and
    /// one stable member. Reusing its session ID proves restoration across launch.
    @MainActor
    func testWriteCloseReopenAndContinueDraftAfterRelaunch() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-rating-draft-ui-test"]
        app.launchEnvironment["TMC_RATING_DRAFT_UI_SESSION_ID"] = UUID().uuidString
        app.launch()

        let firstPart = "Erster Absatz.\n\nNoch nicht fertig: "
        let continuation = "jetzt fortgesetzt."
        openEditor(in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(firstPart)
        closeEditor(in: app)

        openRatings(in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].waitForExistence(timeout: 5))
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, firstPart)
        closeEditor(in: app)

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
        app.terminate()
        app.launch()

        openEditor(in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].waitForExistence(timeout: 5))
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, firstPart)
        // This short text fits inside the editor. Tapping its empty lower area puts
        // the caret after the text without a language-dependent edit menu.
        comment.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        comment.typeText(continuation)
        closeEditor(in: app)
        openRatings(in: app)
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, firstPart + continuation)
        closeEditor(in: app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
    }

    @MainActor
    private func openEditor(in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        app.buttons["rating.fixture.openMovie"].tap()
        openRatings(in: app)
    }

    @MainActor
    private func openRatings(in app: XCUIApplication) {
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func closeEditor(in app: XCUIApplication) {
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<14 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
