import XCTest

final class RatingEditorThemeUITests: RatingFlowUITestCase {
    @MainActor
    func testThemeRoundTripKeepsFocusedUnsavedReviewAndMember() throws {
        let app = launchFixture(extraArguments: ["-rating-ui-editor-theme", "redCarpet"])
        openDirect(in: app)
        assertActiveMember("Offline-Testmitglied", in: app)
        let verdict = app.sliders["rating.editor.verdict"]
        reveal(verdict, in: app)
        verdict.adjust(toNormalizedSliderPosition: 0.8)
        let selection = try XCTUnwrap(verdict.value as? String)
        XCTAssertNotEqual(selection, "Nicht vergeben")
        let text = "Die Musik bleibt."
        enterComment(text, in: app)
        let comment = app.textViews["rating.editor.comment"]
        let keyboard = app.keyboards.firstMatch
        let keyboardWasVisible = keyboard.waitForExistence(timeout: 2)
        let control = app.buttons["rating.fixture.editor.theme"]
        let initialCounts = try counts(control, phase: "redCarpet|ready")
        XCTAssertGreaterThan(try XCTUnwrap(initialCounts.first), 0)
        for theme in ["driveIn", "redCarpet"] {
            XCTAssertTrue(control.isHittable && control.isEnabled)
            control.tap()
            let currentCounts = try counts(control, phase: "\(theme)|stable")
            XCTAssertEqual(currentCounts, initialCounts)
            XCTAssertTrue(app.buttons["rating.editor.close"].exists)
            let saveButton = app.buttons["rating.editor.save"]
            XCTAssertTrue(saveButton.isEnabled && saveButton.isHittable)
            XCTAssertFalse(app.staticTexts["rating.flow.feedback"].exists)
            XCTAssertEqual(comment.value as? String, text)
            XCTAssertEqual(verdict.value as? String, selection)
            assertActiveMember("Offline-Testmitglied", in: app)
            if keyboardWasVisible { XCTAssertTrue(keyboard.exists) }
        }
        // Type without tapping the editor again, including with a hardware keyboard.
        comment.typeText("!")
        assertComment(text + "!", in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
        openDirect(in: app)
        assertComment(text + "!", in: app)
        XCTAssertEqual(verdict.value as? String, selection)
    }

    @MainActor
    func testDriveInGroupReviewAtAccessibilitySize() throws {
        let app = launchFixture(extraArguments: [
            "-rating-ui-editor-theme", "driveIn", "-rating-ui-group-review",
            "-rating-ui-narrow-screen", "-rating-ui-large-text", "-rating-ui-reduce-transparency",
            "-rating-ui-editor-contrast"
        ])
        app.buttons["rating.fixture.openGroupRatings"].tap()
        let control = app.buttons["rating.fixture.editor.theme"]
        _ = try counts(control, phase: "driveIn|reading")
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        let open = app.buttons["Ganze Rezension von Zweites Testmitglied lesen"]
        for _ in 0..<20 {
            if open.exists && open.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(open.isHittable)
        open.tap()
        XCTAssertTrue(app.navigationBars["Rezension"].waitForExistence(timeout: 5))
        let end = NSPredicate(format: "label CONTAINS %@", "Letzter Absatz der vollständigen Rezension.")
        XCTAssertTrue(app.staticTexts.matching(end).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
    }

    @MainActor
    private func counts(_ control: XCUIElement, phase: String) throws -> [Int] {
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        let predicate = NSPredicate(format: "value BEGINSWITH %@", phase + "|")
        let settled = XCTNSPredicateExpectation(predicate: predicate, object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 6), .completed, "Status: \(String(describing: control.value))")
        let value = try XCTUnwrap(control.value as? String)
        let fields = value.split(separator: "|").dropFirst(2)
        let counts = fields.compactMap { Int($0) }
        XCTAssertEqual(counts.count, 2)
        return counts
    }
}
