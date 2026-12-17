import XCTest

final class AppShellRatingHandoffUITests: AppShellUITestCase {
    @MainActor
    func testGlobalNavigationCheckpointsTheSingleEditorAndRestoresDraftWithoutSubmitting() {
        let app = launchShell()
        selectTab("Entdecken", rawValue: "discover", in: app)
        fixtureAction("rating", in: app)
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        enterDraft("Entwurf aus der produktiven Shell.", in: app)
        app.buttons["shell.fixture.rating.activity"].tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        assertDraft("Entwurf aus der produktiven Shell.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        app.buttons["shell.fixture.rating.discover"].tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedTab", equals: "discover", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testFailedDraftCheckpointKeepsEditorAndHeldRequestUntilExplicitRetrySucceeds() {
        let app = launchShell()
        fixtureAction("rating", in: app)
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        enterDraft("Trotz Schreibfehler bleibt dieser Entwurf erhalten.", in: app)
        app.buttons["shell.fixture.rating.activity"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        XCTAssertTrue(close.exists)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        assertDraft("Trotz Schreibfehler bleibt dieser Entwurf erhalten.", in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        fixtureAction("rating", in: app)
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        assertDraft("Trotz Schreibfehler bleibt dieser Entwurf erhalten.", in: app)
    }

    @MainActor
    func testPushFromProductiveMovieDetailRatingWaitsForFailedCheckpointThenOpensActivityOnce() {
        let app = launchShell()
        fixtureAction("movie", in: app)
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        enterDraft("Entwurf aus dem echten Filmdetail.", in: app)
        app.buttons["shell.fixture.rating.push"].tap()
        let retry = app.buttons["shell.rating.retryNavigation"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8), heldRatingEvidence(in: app))
        assertHeldRatingControls(in: app)
        XCTAssertTrue(close.exists)
        assertDraft("Entwurf aus dem echten Filmdetail.", in: app)
        app.buttons["shell.fixture.rating.draftFailure"].tap()
        retry.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        fixtureAction("rating", in: app)
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        assertDraft("Entwurf aus dem echten Filmdetail.", in: app)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
    }

    @MainActor
    private func enterDraft(_ value: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText(value)
    }

    @MainActor
    private func assertDraft(_ value: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed)
    }
}
