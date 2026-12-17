import XCTest

final class ClubRatingDraftPresentationUITests: ClubRatingDraftUITestCase {
    @MainActor
    func testPreviewCapsAtThreeKeepsFullMissingCountAndOpensAllDraftsWithPartialFailure() {
        let app = launchDrafts()
        let first = app.buttons["shell.club.draft.resume.\(missingMovieID)"]
        reveal(first, in: app)
        let preview = app.scrollViews["shell.tab.club"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.draft.resume."))
        XCTAssertEqual(preview.count, 3)
        XCTAssertTrue(first.exists)
        XCTAssertTrue(app.buttons["shell.club.draft.resume.\(ratedID)"].exists)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(fourthID)"].exists)
        XCTAssertEqual(app.staticTexts["shell.club.draft.kind.\(ratedID)"].label, "Angefangene Änderung")
        XCTAssertFalse(app.buttons["shell.club.rating.\(missingMovieID)"].exists)
        XCTAssertFalse(app.staticTexts[rawNew].exists)
        checkMissingCount(3, in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        tapClub("drafts.all", in: app)
        XCTAssertTrue(app.navigationBars["Bewertungsentwürfe"].waitForExistence(timeout: 5))
        let complete = app.scrollViews["shell.club.drafts.list"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.draft.resume."))
        XCTAssertEqual(complete.count, 4)
        let problem = app.staticTexts["shell.club.drafts.problem.\(corruptID)"]
        reveal(problem, in: app)
        XCTAssertTrue(problem.exists)
        resume(fourthID, in: app)
        assertRaw("Weiterer lokaler Entwurf 3", in: app)
        closeEditor(in: app)
        XCTAssertTrue(app.navigationBars["Bewertungsentwürfe"].exists)
    }

    @MainActor
    func testNewDraftSurvivesResumeAndRelaunchThenExplicitSubmissionUpdatesHome() {
        let app = launchDrafts(arguments: ["-club-rating-save-check"])
        waitLabel("shell.fixture.drafts.resumable", equals: "4/true", in: app)
        resume(missingMovieID, in: app)
        assertRaw(rawNew, in: app)
        XCTAssertFalse(app.buttons["rating.draft.continue"].exists)
        closeEditor(in: app)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.drafts.resumable", equals: "4/true", in: app)
        checkMissingCount(3, in: app)
        resume(missingMovieID, in: app)
        assertRaw(rawNew, in: app)
        let save = app.buttons["rating.editor.save"]
        reveal(save, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.save").count, 1)
        XCTAssertTrue(save.isHittable)
        XCTAssertTrue(save.isEnabled)
        let feedback = app.staticTexts["rating.flow.feedback"]
        XCTAssertFalse(feedback.exists)
        save.tap()
        XCTAssertTrue(feedback.waitForExistence(timeout: 5), saveDiagnostic(in: app))
        XCTAssertEqual(feedback.label, "Bewertung gespeichert", saveDiagnostic(in: app))
        XCTAssertFalse(save.isEnabled, saveDiagnostic(in: app))
        closeEditor(in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "1", in: app)
        waitLabel("shell.fixture.drafts.resumable", equals: "3/false", in: app)
        checkMissingCount(2, in: app)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(missingMovieID)"].exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.submittedRatingCount", equals: "1", in: app)
        waitLabel("shell.fixture.drafts.resumable", equals: "3/false", in: app)
        checkMissingCount(2, in: app)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(missingMovieID)"].exists)
    }

    @MainActor
    private func saveDiagnostic(in app: XCUIApplication) -> String {
        let status = app.staticTexts["shell.fixture.drafts.saveStatus"]
        if status.exists { return "Abgabe im Entwurfseditor. \(status.label)" }
        let submitted = app.staticTexts["shell.fixture.submittedRatingCount"]
        let count = submitted.exists ? submitted.label : "unbekannt"
        return "Kein sichtbarer Entwurfsstatus. Beiträge \(count), Editor offen \(app.buttons["rating.editor.close"].exists)."
    }

    @MainActor
    func testChangedSavedRatingRetainsConflictChoiceAndExplicitDiscardRestoresSavedBaseline() {
        let app = launchDrafts(scenario: "draft-conflict")
        resume(ratedID, in: app)
        let choose = app.buttons["rating.draft.continue"]
        reveal(choose, in: app)
        XCTAssertTrue(choose.exists)
        XCTAssertFalse(app.buttons["rating.editor.save"].isEnabled)
        choose.tap()
        assertRaw(rawChange, in: app)
        let discard = app.buttons["rating.draft.discard"]
        reveal(discard, in: app)
        discard.tap()
        assertRaw("Eine vorhandene gemeinsame Bewertung.", in: app)
        closeEditor(in: app)
        checkMissingCount(3, in: app)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(ratedID)"].exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        checkMissingCount(3, in: app)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(ratedID)"].exists)
    }

    @MainActor
    func testLargeTextKeepsFullTitleExplicitResumeAndListReachable() {
        let app = launchDrafts(arguments: ["-club-rating-save-check", "-shell-ui-scroll-viewport",
            "-shell-ui-start-narrow", "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"])
        resume(missingMovieID, in: app)
        assertRaw(rawNew, in: app)
        closeEditor(in: app)
        tapClub("drafts.all", in: app)
        resume(fourthID, in: app)
        assertRaw("Weiterer lokaler Entwurf 3", in: app)
    }

    @MainActor
    func testMissingProfileShowsTheExistingSelectionHintAndNoForeignDrafts() {
        let app = launchDrafts(scenario: "no-profile")
        let hint = app.buttons["shell.club.choose-profile"]
        reveal(hint, in: app)
        XCTAssertTrue(hint.exists)
        XCTAssertFalse(app.buttons["shell.club.draft.resume.\(missingMovieID)"].exists)
        XCTAssertFalse(app.staticTexts["shell.club.drafts.empty"].exists)
    }

    @MainActor
    func testOrdinaryEditorStagingAppearsAsResumeWithoutFulfillingTheOpenContribution() {
        let app = launchDrafts(arguments: ["-club-rating-staging-history"])
        resume(missingMovieID, in: app)
        let discard = app.buttons["rating.draft.discard"]
        reveal(discard, in: app)
        discard.tap()
        XCTAssertTrue(discard.waitForNonExistence(timeout: 5))
        closeEditor(in: app)
        let start = app.buttons["shell.club.rating.\(missingMovieID)"]
        reveal(start, in: app)
        start.tap()
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Neu begonnen und noch nicht abgegeben.")
        closeEditor(in: app)
        waitLabel("shell.fixture.drafts.resumable", equals: "4/true", in: app)
        checkMissingCount(3, in: app)
        XCTAssertFalse(start.exists)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        resume(missingMovieID, in: app)
        assertRaw("Neu begonnen und noch nicht abgegeben.", in: app)
    }
}
