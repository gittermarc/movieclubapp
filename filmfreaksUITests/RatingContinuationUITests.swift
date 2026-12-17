import CoreGraphics
import XCTest

final class RatingContinuationUITests: ClubRatingDraftUITestCase {
    // Use the same isolated store and seeds as the draft submission test.
    // Neither row of injected navigation controls belongs below the save bar.
    @MainActor
    private func launchContinuation(arguments: [String] = []) -> XCUIApplication {
        launchDrafts(arguments: ["-club-rating-save-check"] + arguments)
    }

    @MainActor
    func testExistingFilterEntryStaysAFilterAndNormalSaveKeepsTheEditorOpen() {
        let app = launchContinuation()
        tapClub("missing-ratings", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        selectTab("Club", rawValue: "club", in: app)
        tapClub("start-rating-run", in: app)
        assertRaw(rawNew, in: app)
        let title = app.staticTexts["rating.flow.movieTitle"].label
        let normal = app.buttons["rating.editor.save"]
        assertFixedAction(normal, in: app)
        XCTAssertTrue(normal.isEnabled)
        normal.tap()
        XCTAssertTrue(app.staticTexts["rating.flow.feedback"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.feedback"].label, "Bewertung gespeichert")
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, title)
        XCTAssertFalse(app.alerts["Bewertungsdurchlauf abgeschlossen"].exists)
        XCTAssertFalse(app.buttons["rating.editor.saveAndContinue"].isEnabled)
        closeEditor(in: app)
    }

    @MainActor
    func testThreeDraftsContinueInOrderAndLastSaveEndsOnlyAfterExplicitSubmission() {
        let app = launchContinuation()
        tapClub("start-rating-run", in: app)
        assertRaw(rawNew, in: app)
        waitLabel("rating.continuation.remaining", equals: "Danach noch 2 Bewertungen", in: app)
        saveAndContinue(in: app, nextTitle: "Noch offener Club-Film 5")
        assertRaw("Weiterer lokaler Entwurf 2", in: app)
        waitLabel("rating.continuation.remaining", equals: "Danach noch 1 Bewertung", in: app)
        saveAndContinue(in: app, nextTitle: "Noch offener Club-Film 6")
        assertRaw("Weiterer lokaler Entwurf 3", in: app)
        waitLabel("rating.continuation.remaining", equals: "Letzte Bewertung in diesem Durchlauf", in: app)
        let last = app.buttons["rating.editor.saveAndContinue"]
        XCTAssertEqual(last.label, "Speichern & abschließen")
        XCTAssertTrue(app.buttons["rating.editor.save"].exists)
        assertFixedAction(last, in: app)
        XCTAssertTrue(last.isEnabled)
        last.tap()
        let complete = app.alerts["Bewertungsdurchlauf abgeschlossen"]
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        // The native alert can expose the text without its SwiftUI identifier.
        if complete.staticTexts["rating.continuation.complete"].exists {
            XCTAssertTrue(app.staticTexts["rating.continuation.complete"].label.contains("keine weiteren"))
        } else {
            let message = "Es sind keine weiteren eigenen Bewertungen offen. Dein Durchlauf ist abgeschlossen."
            XCTAssertEqual(complete.staticTexts.matching(NSPredicate(format: "label == %@", message)).count, 1)
        }
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        complete.buttons["OK"].tap()
        XCTAssertTrue(complete.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.saveAndContinue"].exists)
    }

    @MainActor
    func testEditorCanStartAContinuationWhileKeyboardIsVisible() {
        let app = launchContinuation()
        resume(missingMovieID, in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("\nEine bewusste Ergänzung mit Tastatur.")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        let normal = app.buttons["rating.editor.save"]
        let next = app.buttons["rating.editor.saveAndContinue"]
        XCTAssertTrue(normal.isHittable)
        XCTAssertTrue(next.isHittable)
        XCTAssertGreaterThanOrEqual(normal.frame.height, 44)
        XCTAssertGreaterThanOrEqual(next.frame.height, 44)
        XCTAssertLessThanOrEqual(next.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
        XCTAssertTrue(next.isEnabled)
        next.tap()
        waitLabel("rating.flow.movieTitle", equals: "Noch offener Club-Film 5", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
    }

    @MainActor
    func testLargeTextStacksBothActionsAndGroupReaderStillHasItsOwnNavigation() {
        let app = launchContinuation(arguments: ["-shell-ui-start-narrow", "-shell-ui-scroll-viewport",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"])
        tapClub("start-rating-run", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        assertRaw(rawNew, in: app)
        let normal = app.buttons["rating.editor.save"]
        let next = app.buttons["rating.editor.saveAndContinue"]
        XCTAssertTrue(normal.isHittable && next.isHittable)
        XCTAssertGreaterThanOrEqual(normal.frame.height, 44)
        XCTAssertGreaterThanOrEqual(next.frame.height, 44)
        XCTAssertGreaterThanOrEqual(next.frame.minY, normal.frame.maxY)
        let group = app.buttons["rating.area.group"].exists
            ? app.buttons["rating.area.group"] : app.buttons["Gruppe"]
        group.tap()
        XCTAssertFalse(normal.exists)
        XCTAssertFalse(next.exists)
        let own = app.buttons["rating.area.own"].exists
            ? app.buttons["rating.area.own"] : app.buttons["Meine Bewertung"]
        own.tap()
        XCTAssertTrue(normal.isHittable && next.isHittable)
        XCTAssertTrue(next.isEnabled)
        next.tap()
        waitLabel("rating.flow.movieTitle", equals: "Noch offener Club-Film 5", in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
    }

    @MainActor
    private func saveAndContinue(in app: XCUIApplication, nextTitle: String) {
        let next = app.buttons["rating.editor.saveAndContinue"]
        assertFixedAction(next, in: app)
        XCTAssertEqual(next.label, "Speichern & weiter")
        XCTAssertTrue(next.isEnabled)
        next.tap()
        waitLabel("rating.flow.movieTitle", equals: nextTitle, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
    }

    // The safe-area inset is outside the scrolling content. A swipe through
    // the form can edit a criterion and cannot bring this button into view.
    @MainActor
    private func assertFixedAction(_ button: XCUIElement, in app: XCUIApplication,
                                   file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(button.exists, file: file, line: line)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        let window = app.windows.firstMatch.frame
        let frame = button.frame
        XCTAssertTrue(window.contains(frame), "Aktion \(frame) außerhalb des Fensters \(window)",
                      file: file, line: line)
    }
}
