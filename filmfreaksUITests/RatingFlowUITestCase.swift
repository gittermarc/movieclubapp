import XCTest
import CoreGraphics

/// Shared drivers for the explicit, local-only Debug fixture. Every test gets an
/// isolated directory/defaults suite; a test may reuse its app for relaunch checks.
class RatingFlowUITestCase: XCTestCase {
    let primaryMovieID = "ACBAE11B-5771-45BC-A658-C6BC9BD88194"

    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func launchFixture(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-rating-draft-ui-test"] + extraArguments
        app.launchEnvironment["TMC_RATING_DRAFT_UI_SESSION_ID"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        return app
    }

    @MainActor
    func openDirect(in app: XCUIApplication, style: String = "cards") {
        app.buttons["rating.fixture.style.\(style)"].tap()
        if style == "grid" {
            let poster = app.buttons["rating.movie.grid.\(primaryMovieID)"]
            XCTAssertTrue(poster.waitForExistence(timeout: 5))
            poster.press(forDuration: 1)
        }
        let open = app.buttons["rating.movie.open.\(primaryMovieID)"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
    }

    @MainActor
    func enterComment(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(text)
    }

    @MainActor
    func assertComment(_ text: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed, file: file, line: line)
    }

    @MainActor
    func fixtureAction(_ action: String, in app: XCUIApplication) {
        let menus = app.buttons.matching(identifier: "rating.fixture.actions")
        XCTAssertTrue(menus.firstMatch.waitForExistence(timeout: 5))
        // SwiftUI can retain the root toolbar below the modal in the tree.
        // Choose the visible sheet control instead of that occluded first match.
        guard let menu = menus.allElementsBoundByIndex.first(where: { $0.isHittable }) else {
            XCTFail("Keine sichtbare Fixture-Teststeuerung")
            return
        }
        menu.tap()
        let button = app.buttons["rating.fixture.\(action)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
    }

    @MainActor
    func closeFlow(in app: XCUIApplication) {
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func save(in app: XCUIApplication) {
        let button = app.buttons["rating.editor.save"]
        reveal(button, in: app)
        XCTAssertTrue(button.isEnabled)
        button.tap()
    }

    @MainActor
    func assertNoDetailSideEffects(in app: XCUIApplication) {
        XCTAssertEqual(app.staticTexts["rating.fixture.watchedDate"].label, "Sehdatum fehlt")
        XCTAssertEqual(app.staticTexts["rating.fixture.detailCount"].label, "Detailaufrufe: 0")
    }

    @MainActor
    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        for _ in 0..<12 {
            if element.exists && element.isHittable { return }
            app.swipeDown()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
