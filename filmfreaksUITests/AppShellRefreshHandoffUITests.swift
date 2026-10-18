import XCTest

final class AppShellRefreshHandoffUITests: AppShellRefreshUITestCase {
    @MainActor
    func testConcurrentActivationJoinsHeldStartupWithoutParallelCascades() {
        let app = launchRefresh("held-domain")
        waitLabel("shell.fixture.refresh.activeReads", equals: "1", in: app)
        fixtureAction("refresh.activate", in: app)
        fixtureAction("refresh.activate", in: app)
        waitLabel("shell.fixture.refresh.discoveryCount", equals: "1", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "0", in: app)
        fixtureAction("refresh.release", in: app)
        waitLabel("shell.fixture.refresh.status", equals: "succeeded", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testEarlyMoviePushWaitsForQuickstartAndTheSharedHeldRefreshExactlyOnce() {
        let app = launchRefresh("held-domain", arguments: [
            "-shell-ui-quickstart", "-shell-ui-early-push", "-shell-ui-push-scenario", "movie"
        ])
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForNonExistence(timeout: 5))
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        fixtureAction("refresh.release", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushEnqueueCount", equals: "1", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testRetryDoesNotCloseOrSubmitAnEditorOpenedWhileReadIsRunning() {
        let app = launchRefresh()
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        fixtureAction("refresh.hold", in: app)
        fixtureAction("refresh.retry", in: app)
        waitLabel("shell.fixture.refresh.activeReads", equals: "1", in: app)
        fixtureAction("rating", in: app)
        let comment = app.textViews["rating.editor.comment"]
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Neue Eingabe während der gemeinsamen Wiederholung.")
        let release = app.buttons["shell.fixture.refresh.release"]
        XCTAssertTrue(release.waitForExistence(timeout: 5))
        release.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        XCTAssertEqual(comment.value as? String, "Neue Eingabe während der gemeinsamen Wiederholung.")
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.refresh.completedCount", equals: "2", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        assertNoParallelReads(in: app)
        fixtureAction("rating", in: app)
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, "Neue Eingabe während der gemeinsamen Wiederholung.")
    }
}
