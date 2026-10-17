import XCTest
import CoreGraphics

final class RatingMemberCheckpointUITests: RatingFlowUITestCase {
    @MainActor
    func testMissingProfileCanBeSelectedInsideRatingFlow() {
        let app = launchFixture(extraArguments: ["-rating-ui-no-profile"])
        openDirect(in: app)
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
        selectMember(firstMemberID, in: app)
        enterComment("Profil direkt gewählt.", in: app)
        save(in: app)
        assertSavedFeedback(in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 1")
    }

    @MainActor
    func testExplicitMemberSwitchWaitsForDraftFlushAndKeepsBothDrafts() {
        let app = launchFixture(extraArguments: ["-rating-ui-hold-checkpoint"])
        openDirect(in: app)
        enterComment("Erster Entwurf vor dem Wechsel.", in: app)
        selectMember(secondMemberID, in: app)
        XCTAssertTrue(app.activityIndicators["rating.member.progress"].waitForExistence(timeout: 5))
        assertActiveMember("Offline-Testmitglied", in: app)
        fixtureAction("releaseDraft", in: app)
        assertComment("", in: app)
        enterComment("Zweiter getrennter Entwurf.", in: app)
        selectMember(firstMemberID, in: app)
        assertComment("Erster Entwurf vor dem Wechsel.", in: app)
        selectMember(secondMemberID, in: app)
        assertComment("Zweiter getrennter Entwurf.", in: app)
    }

    @MainActor
    func testFailedMemberCheckpointKeepsCurrentProfileAndInputUntilRetry() {
        let app = launchFixture()
        openDirect(in: app)
        fixtureAction("draftFailure", in: app)
        enterComment("Dieser Entwurf darf nicht verloren gehen.", in: app)
        selectMember(secondMemberID, in: app)
        XCTAssertTrue(app.staticTexts["rating.member.error"].waitForExistence(timeout: 5))
        assertActiveMember("Offline-Testmitglied", in: app)
        assertComment("Dieser Entwurf darf nicht verloren gehen.", in: app)
        fixtureAction("draftFailure", in: app)
        selectMember(secondMemberID, in: app)
        assertComment("", in: app)
        assertActiveMember("Zweites Testmitglied", in: app)
        selectMember(firstMemberID, in: app)
        assertComment("Dieser Entwurf darf nicht verloren gehen.", in: app)
    }

    @MainActor
    func testTypingDuringSaveRetainsNewerDraftAndDoesNotShowStaleSuccess() {
        let app = launchFixture(extraArguments: ["-rating-ui-hold-cleanup"])
        openDirect(in: app)
        enterComment("Abgegebener Stand.", in: app)
        save(in: app)
        let saveButton = app.buttons["rating.editor.save"]
        let disabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: saveButton)
        XCTAssertEqual(XCTWaiter.wait(for: [disabled], timeout: 3), .completed)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        XCTAssertTrue(comment.isEnabled)
        comment.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        comment.typeText(" Neuer Entwurfsstand.")
        fixtureAction("releaseDraft", in: app)
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: saveButton)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 5), .completed)
        assertComment("Abgegebener Stand. Neuer Entwurfsstand.", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        XCTAssertFalse(app.staticTexts["rating.flow.feedback"].exists)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.savedComment"].label, "Abgegebener Stand.")
        openDirect(in: app)
        assertComment("Abgegebener Stand. Neuer Entwurfsstand.", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
        XCTAssertFalse(app.buttons["rating.draft.continue"].exists)
    }
}
