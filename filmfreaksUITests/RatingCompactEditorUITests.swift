import XCTest
import CoreGraphics

final class RatingCompactEditorUITests: RatingFlowUITestCase {
    private let expectedScores = "Action=3;Spannung=2;Emotion=1;Humor=2;Musik=3;Anspruch=1;Erotik=2"

    @MainActor
    func testVerdictCommentAndSaveAreVisibleImmediatelyOnFirstEntry() {
        let app = launchFixture()
        openDirect(in: app)
        let verdict = app.sliders["rating.editor.verdict"]
        XCTAssertTrue(verdict.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Entwurf fortsetzen")
        XCTAssertEqual(app.buttons.matching(identifier: "rating.member.open").count, 1)
        XCTAssertEqual(app.sliders.matching(identifier: "rating.editor.verdict").count, 1)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        XCTAssertTrue(verdict.isHittable)
        XCTAssertTrue(app.textViews["rating.editor.comment"].isHittable)
        XCTAssertTrue(app.buttons["rating.editor.save"].isHittable)
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
        XCTAssertFalse(app.sliders["rating.criteria.Action"].exists)
    }

    @MainActor
    func testCriteriaExpansionPersistsWithoutCreatingDraftOrSubmission() {
        let app = launchFixture()
        openDirect(in: app)
        let disclosure = app.buttons["rating.criteria.toggle"]
        reveal(disclosure, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.criteria.toggle").count, 1)
        XCTAssertEqual(disclosure.value as? String, "Eingeklappt")
        disclosure.tap()
        XCTAssertTrue(app.sliders["rating.criteria.Action"].waitForExistence(timeout: 3))
        XCTAssertEqual(disclosure.value as? String, "Ausgeklappt")
        XCTAssertEqual(app.sliders.matching(identifier: "rating.criteria.Action").count, 1)
        XCTAssertEqual(app.sliders["rating.criteria.Action"].label, "Action")
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        openDirect(in: app)
        XCTAssertTrue(disclosure.waitForExistence(timeout: 3))
        XCTAssertEqual(disclosure.value as? String, "Ausgeklappt")
        XCTAssertTrue(app.sliders["rating.criteria.Action"].exists)
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
        reveal(disclosure, in: app)
        disclosure.tap()
        XCTAssertTrue(app.sliders["rating.criteria.Action"].waitForNonExistence(timeout: 3))
        XCTAssertEqual(disclosure.value as? String, "Eingeklappt")
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
    }

    @MainActor
    func testCollapsedStoredCriteriaSurviveCommentAndVerdictChanges() {
        let app = launchFixture(extraArguments: ["-rating-ui-seeded-criteria"])
        openDirect(in: app)
        XCTAssertFalse(app.sliders["rating.criteria.Action"].exists)
        let disclosure = app.buttons["rating.criteria.toggle"]
        reveal(disclosure, in: app)
        let summary = app.staticTexts["rating.criteria.summary"]
        if summary.exists { XCTAssertEqual(summary.label, "7 von 7 bewertet") }
        else { XCTAssertTrue(disclosure.label.contains("7 von 7 bewertet")) }
        assertComment("Bereits gespeichert.", in: app)
        appendComment(" Neuer Kommentar.", in: app)
        let verdict = app.sliders["rating.editor.verdict"]
        reveal(verdict, in: app)
        verdict.adjust(toNormalizedSliderPosition: 0.9)
        save(in: app)
        assertSavedFeedback(in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedScores"].label, expectedScores)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedVerdict"].label, "Fazit: 9")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedComment"].label, "Bereits gespeichert. Neuer Kommentar.")
        openDirect(in: app)
        XCTAssertFalse(app.sliders["rating.criteria.Action"].exists)
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
        assertComment("Bereits gespeichert. Neuer Kommentar.", in: app)
        reveal(verdict, in: app)
        verdict.adjust(toNormalizedSliderPosition: 0)
        save(in: app)
        assertSavedFeedback(in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedVerdict"].label, "Fazit: nicht vergeben")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedScores"].label, expectedScores)
    }

    @MainActor
    func testTextOnlySaveStaysOpenAndDoesNotAssignCriteriaOrVerdict() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Nur mein schriftlicher Eindruck.", in: app)
        save(in: app)
        assertSavedFeedback(in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedScores"].label,
                       "Action=0;Spannung=0;Emotion=0;Humor=0;Musik=0;Anspruch=0;Erotik=0")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedVerdict"].label, "Fazit: nicht vergeben")
    }

    @MainActor
    func testVerdictOnlySaveDoesNotAssignCriteriaOrComment() {
        let app = launchFixture()
        openDirect(in: app)
        app.sliders["rating.editor.verdict"].adjust(toNormalizedSliderPosition: 0.8)
        save(in: app)
        assertSavedFeedback(in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedVerdict"].label, "Fazit: 8")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedComment"].label, "Kein Kommentar")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedScores"].label,
                       "Action=0;Spannung=0;Emotion=0;Humor=0;Musik=0;Anspruch=0;Erotik=0")
    }

    @MainActor
    func testCriteriaOnlyContributionUsesExistingThreeStepScale() {
        let app = launchFixture()
        openDirect(in: app)
        let disclosure = app.buttons["rating.criteria.toggle"]
        reveal(disclosure, in: app)
        disclosure.tap()
        let action = app.sliders["rating.criteria.Action"]
        reveal(action, in: app)
        positionCriterionAboveSaveBar(action, in: app)
        action.adjust(toNormalizedSliderPosition: 1)
        XCTAssertEqual(action.value as? String, "3 / 3",
                       "Der Regler hat die höchste Stufe nicht übernommen. Rahmen \(action.frame)")
        save(in: app)
        assertSavedFeedback(in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedScores"].label,
                       "Action=3;Spannung=0;Emotion=0;Humor=0;Musik=0;Anspruch=0;Erotik=0")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedVerdict"].label, "Fazit: nicht vergeben")
        XCTAssertEqual(app.staticTexts["rating.fixture.savedComment"].label, "Kein Kommentar")
    }

    // A partially visible track can be hittable even when the thumb is under
    // the fixed save bar. Leave room for the draft status that appears on edit.
    @MainActor
    private func positionCriterionAboveSaveBar(_ slider: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let bounds = window.frame
        let upper = app.navigationBars["Bewertungen"].frame.maxY + 64
        let bottom = app.buttons["rating.editor.save"].frame.minY - 60
        let height = bottom - upper
        guard height > 88 else {
            XCTFail("Kein freier Bereich für den Kriterienregler zwischen \(upper) und \(bottom)")
            return
        }
        let origin = window.coordinate(withNormalizedOffset: .zero)
        for _ in 0..<3 {
            let track = slider.frame
            if track.minY >= upper, track.maxY <= bottom { break }
            // Start in the form padding so no rating changes during scrolling.
            let x = max(4, track.minX - bounds.minX - 10)
            let center = upper + height / 2 - bounds.minY
            let half = (track.minY < upper ? -1 : 1) * height * 0.18
            let start = origin.withOffset(CGVector(dx: x, dy: center + half))
            let end = origin.withOffset(CGVector(dx: x, dy: center - half))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.15)
        }
        XCTAssertGreaterThanOrEqual(slider.frame.minY, upper)
        XCTAssertLessThanOrEqual(slider.frame.maxY, bottom)
        XCTAssertTrue(slider.isHittable && slider.isEnabled)
    }

    @MainActor
    func testSaveStaysAboveKeyboardWithAccessibilityTextSize() {
        let app = launchFixture(extraArguments: ["-rating-ui-large-text"])
        openDirect(in: app)
        enterComment("Große Schrift und offene Tastatur.", in: app)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        let button = app.buttons["rating.editor.save"]
        XCTAssertTrue(button.isHittable)
        XCTAssertTrue(button.isEnabled)
        XCTAssertLessThanOrEqual(button.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
        button.tap()
        assertSavedFeedback(in: app)
        assertComment("Große Schrift und offene Tastatur.", in: app)
    }

    @MainActor
    func testGroupAndFullReviewAreAvailableBeforeOwnContribution() {
        let app = launchFixture(extraArguments: ["-rating-ui-group-review"])
        openDirect(in: app)
        showArea("group", in: app)
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        let review = app.buttons["Ganze Rezension von Zweites Testmitglied lesen"]
        reveal(review, in: app)
        review.tap()
        XCTAssertTrue(app.navigationBars["Rezension"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        XCTAssertFalse(app.buttons["rating.area.own"].exists)
        let fullReview = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Letzter Absatz der vollständigen Rezension.")).firstMatch
        XCTAssertTrue(fullReview.exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        showArea("own", in: app)
        XCTAssertTrue(app.buttons["rating.editor.save"].exists)
        assertComment("", in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 1")
    }

    @MainActor
    func testGroupEntryOpensGroupAreaInitially() {
        let app = launchFixture(extraArguments: ["-rating-ui-group-review"])
        app.buttons["rating.fixture.openGroupRatings"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Entwurf fortsetzen")
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        XCTAssertTrue(app.buttons["Ganze Rezension von Zweites Testmitglied lesen"].exists)
        showArea("own", in: app)
        XCTAssertTrue(app.buttons["rating.editor.save"].exists)
    }

    @MainActor
    private func appendComment(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        comment.typeText(text)
    }
}
