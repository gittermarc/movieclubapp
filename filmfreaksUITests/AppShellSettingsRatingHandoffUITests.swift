import XCTest
import CoreGraphics

/// The editor-only fixture button calls the shell's real navigationAction(.settings).
final class AppShellSettingsRatingHandoffUITests: AppShellSettingsUITestCase {
    @MainActor
    func testSettingsCheckpointsTheSingleEditorAndRestoresUnsubmittedDraft() {
        let app = launchShell()
        fixtureAction("movie", in: app)
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        enterDraft("Dieser Entwurf bleibt beim Öffnen der Einstellungen erhalten.", in: app)
        app.buttons["shell.fixture.rating.settings"].tap()
        assertSingleSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Dieser Entwurf bleibt beim Öffnen der Einstellungen erhalten.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
    }

    @MainActor
    func testSettingsWaitsForExplicitCheckpointRetryAfterDraftWriteFailure() {
        let app = launchShell()
        fixtureAction("rating", in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        enterDraft("Auch mit Schreibfehler bleibt mein Bewertungstext erhalten.", in: app)
        app.buttons["shell.fixture.rating.settings"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.navigationBars["Einstellungen"].exists)
        assertDraft("Auch mit Schreibfehler bleibt mein Bewertungstext erhalten.", in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        assertSingleSettings(in: app)
        leaveSettings(in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Auch mit Schreibfehler bleibt mein Bewertungstext erhalten.", in: app)
    }

    @MainActor
    func testSettingsDuringAnExplicitSavePreservesInputTypedWhileCleanupIsHeld() {
        let app = launchShell(arguments: ["-shell-ui-hold-draft-cleanup"])
        fixtureAction("rating", in: app)
        enterDraft("Bewusst gespeicherter Text.", in: app)
        let save = app.buttons["rating.editor.save"]
        reveal(save, in: app)
        save.tap()
        let saving = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: save)
        XCTAssertEqual(XCTWaiter.wait(for: [saving], timeout: 5), .completed)
        let release = heldCleanupButton(in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        XCTAssertTrue(comment.isEnabled)
        continueTypingWhileHeld(in: comment, original: "Bewusst gespeicherter Text.", app: app)
        app.buttons["shell.fixture.rating.settings"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.navigationBars["Einstellungen"].exists)
        XCTAssertTrue(release.isHittable)
        releaseForPendingNavigation(release, in: app)
        assertSingleSettings(in: app)
        leaveSettings(in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "1", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Bewusst gespeicherter Text. Neue Eingabe während des Speicherns.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        assertRebasedCheckpoint(in: app)
    }

    @MainActor
    private func enterDraft(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(text)
    }

    @MainActor
    private func assertDraft(_ text: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let restored = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 8), .completed)
    }
}
