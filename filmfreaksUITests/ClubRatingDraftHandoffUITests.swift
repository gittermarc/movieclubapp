import XCTest

final class ClubRatingDraftHandoffUITests: ClubRatingDraftUITestCase {
    @MainActor
    func testCapturedTapIsRejectedAfterProfileAndGroupRoundtripsAndDraftRemoval() {
        let app = launchDrafts()
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("drafts.profileRoundtrip", in: app)
        fixtureAction("drafts.execute", in: app)
        assertUnavailable(.context, in: app)
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("drafts.groupRoundtrip", in: app)
        fixtureAction("drafts.execute", in: app)
        assertUnavailable(.context, in: app)
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("drafts.remove", in: app)
        XCTAssertTrue(app.buttons["shell.club.draft.resume.\(missingMovieID)"].waitForNonExistence(timeout: 5))
        fixtureAction("drafts.execute", in: app)
        assertUnavailable(.draft, in: app)
        checkMissingCount(3, in: app)
    }

    @MainActor
    func testRemovedMovieCannotBeRecreatedByCapturedResume() {
        let app = launchDrafts()
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("club.remove-movie", in: app)
        fixtureAction("drafts.execute", in: app)
        assertUnavailable(.draftMovie, in: app)
        checkMissingCount(2, in: app)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(missingMovieID)"].exists)
    }

    @MainActor
    func testResumeFromExistingEditorWaitsForFailedCheckpointAndExplicitRetry() {
        let app = launchDrafts()
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("drafts.otherEditor", in: app)
        assertRaw(rawChange, in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        let comment = app.textViews["rating.editor.comment"]
        comment.tap()
        comment.typeText(" Letzte Eingabe muss erhalten bleiben.")
        let currentRaw = comment.value as? String
        draftEditorAction("execute", in: app)
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        XCTAssertEqual(comment.value as? String, currentRaw)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        assertRaw(rawNew, in: app)
        closeEditor(in: app)
        checkMissingCount(3, in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testProfileChangeWhileCheckpointIsHeldRejectsTheOldResumeAfterRetry() {
        let app = launchDrafts()
        reveal(app.buttons["shell.club.draft.resume.\(missingMovieID)"], in: app)
        fixtureAction("drafts.capture", in: app)
        fixtureAction("drafts.otherEditor", in: app)
        assertRaw(rawChange, in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        app.textViews["rating.editor.comment"].tap()
        app.textViews["rating.editor.comment"].typeText(" Noch nicht gesichert.")
        draftEditorAction("execute", in: app)
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        draftEditorAction("profileRoundtrip", in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        assertUnavailable(.context, in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
