import XCTest
import CoreGraphics

final class AppShellPrecisePushHandoffUITests: AppShellUITestCase {
    @MainActor
    func testPreciseMoviePushPreservesFailedCheckpointUntilExplicitRetryAndRestoresDraft() {
        let app = launchShell(arguments: ["-shell-ui-push-scenario", "movie"])
        fixtureAction("movie", in: app)
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        enterDraft("Ein präziser Push darf diesen Entwurf nicht verlieren.", failingWrites: true, in: app)
        app.buttons["shell.fixture.rating.push"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        assertDraft("Ein präziser Push darf diesen Entwurf nicht verlieren.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        reveal(open, in: app)
        open.tap()
        assertDraft("Ein präziser Push darf diesen Entwurf nicht verlieren.", in: app)
    }

    @MainActor
    func testIncomingRatingPushClosesOwnEditorBeforeOpeningOneReadFirstRatingsHost() {
        let app = launchShell(arguments: ["-shell-ui-push-scenario", "rating"])
        fixtureAction("rating", in: app)
        enterDraft("Mein eigener Entwurf bleibt getrennt vom Push-Kontext.", in: app)
        app.buttons["shell.fixture.rating.push"].tap()
        let title = app.staticTexts["rating.flow.movieTitle"]
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(
            format: "label == %@", "Bereits bewerteter Shell-Film"), object: title)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 10), .completed)
        XCTAssertFalse(app.textViews["rating.editor.comment"].exists)
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Mein eigener Entwurf bleibt getrennt vom Push-Kontext.", in: app)
    }

    @MainActor
    func testPushDuringSaveWaitsForCleanupAndCheckpointsInputTypedAfterSubmission() {
        let app = launchShell(arguments: ["-shell-ui-push-scenario", "movie", "-shell-ui-hold-draft-cleanup"])
        fixtureAction("rating", in: app)
        enterDraft("Bewusst abgegebener Stand.", in: app)
        let save = app.buttons["rating.editor.save"]
        reveal(save, in: app)
        save.tap()
        let saving = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: save)
        XCTAssertEqual(XCTWaiter.wait(for: [saving], timeout: 5), .completed)
        let release = heldCleanupButton(in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        XCTAssertTrue(comment.isEnabled)
        continueTypingWhileHeld(in: comment, original: "Bewusst abgegebener Stand.", app: app)
        app.buttons["shell.fixture.rating.push"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertTrue(release.isHittable)
        releaseForPendingNavigation(release, in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 10),
                      heldRatingEvidence(in: app))
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "1", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Bewusst abgegebener Stand. Neue Eingabe während des Speicherns.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        assertRebasedCheckpoint(in: app)
    }

    @MainActor
    func testEditorOpenedDuringHeldRefreshIsCheckpointedAgainBeforePushNavigation() {
        let app = launchShell(arguments: ["-shell-ui-push-scenario", "movie", "-shell-ui-hold-push-refresh"])
        selectTab("Statistik", rawValue: "stats", in: app)
        fixtureAction("push", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        fixtureAction("rating", in: app)
        enterDraft("Dieser Editor wurde erst während der Push-Aktualisierung geöffnet.", failingWrites: true, in: app)
        app.buttons["shell.fixture.rating.releasePushRefresh"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        assertDraft("Dieser Editor wurde erst während der Push-Aktualisierung geöffnet.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        assertDraft("Dieser Editor wurde erst während der Push-Aktualisierung geöffnet.", in: app)
    }

    @MainActor
    private func enterDraft(_ value: String, failingWrites: Bool = false, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        // Arm the fault before the first edit can schedule a successful write.
        if failingWrites { app.buttons["shell.fixture.rating.draftFailure"].tap() }
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(value)
    }

    @MainActor
    private func assertDraft(_ value: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 8), .completed)
    }
}
