import XCTest
import CoreGraphics

/// Shared drivers for the explicit, local-only Debug fixture. Every test gets an
/// isolated directory/defaults suite; a test may reuse its app for relaunch checks.
class RatingFlowUITestCase: XCTestCase {
    let primaryMovieID = "ACBAE11B-5771-45BC-A658-C6BC9BD88194"
    let firstMemberID = "A69E9B74-0190-42AA-9CA8-47E5632FB08C"
    let secondMemberID = "87D29046-B607-4261-965D-91CC13F4519C"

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
    func selectMember(_ memberID: String, in app: XCUIApplication) {
        let menu = app.buttons["rating.member.open"]
        reveal(menu, in: app)
        menu.tap()
        let member = app.buttons["rating.member.select.\(memberID)"]
        XCTAssertTrue(member.waitForExistence(timeout: 3))
        member.tap()
    }

    @MainActor
    func showArea(_ area: String, in app: XCUIApplication) {
        let identified = app.buttons["rating.area.\(area)"]
        let button = identified.exists ? identified : app.buttons[area == "own" ? "Meine Bewertung" : "Gruppe"]
        reveal(button, in: app)
        button.tap()
    }

    @MainActor
    func assertActiveMember(_ name: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let menu = app.buttons["rating.member.open"]
        XCTAssertEqual(menu.value as? String, name, file: file, line: line)
    }

    @MainActor
    func assertSavedFeedback(in app: XCUIApplication) {
        let feedback = app.staticTexts["rating.flow.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertEqual(feedback.label, "Bewertung gespeichert")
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
