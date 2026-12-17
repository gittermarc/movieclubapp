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
        let app = launchRefresh(arguments: ["-shell-ui-refresh-editor-viewport"])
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
        let release = app.buttons["shell.fixture.refresh.releasePresented"]
        XCTAssertTrue(release.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "shell.fixture.refresh.releasePresented").count, 1)
        XCTAssertTrue(release.isHittable)
        XCTAssertEqual(release.value as? String, "held")
        release.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        XCTAssertEqual(comment.value as? String, "Neue Eingabe während der gemeinsamen Wiederholung.")

        // Check the open editor both immediately and after the retry has returned.
        // Startup also succeeded, so the status alone cannot identify this read.
        let finished = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", "succeeded/2/0"), object: release)
        XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 5), .completed,
                       "Die Wiederholung hat den zweiten Durchlauf im offenen Editor nicht bestätigt.")
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        XCTAssertEqual(comment.value as? String, "Neue Eingabe während der gemeinsamen Wiederholung.")
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertTrue(close.isEnabled)
        print("TMC-FIX04 vor Schließen · \(checkpoint(in: app))")
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8),
                      closeFailure(in: app))
        waitLabel("shell.fixture.refresh.completedCount", equals: "2", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        assertNoParallelReads(in: app)
        fixtureAction("rating", in: app)
        XCTAssertTrue(comment.waitForExistence(timeout: 5))
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, "Neue Eingabe während der gemeinsamen Wiederholung.")
        waitLabel("shell.fixture.refresh.draftCheckpoint", equals: "verified", in: app)
        XCTAssertFalse(app.staticTexts["rating.editor.error"].exists)
    }

    @MainActor
    private func checkpoint(in app: XCUIApplication) -> String {
        let state = app.staticTexts["shell.fixture.refresh.draftCheckpoint"].firstMatch
        let code = state.exists ? state.label : "missing"
        let message = app.staticTexts["rating.editor.error"].firstMatch
        let kind: String
        if !message.exists { kind = "none" }
        else if message.label.hasPrefix("Entwurf konnte nicht gesichert werden") { kind = "flush" }
        else if message.label.hasPrefix("Entwurf konnte nicht geladen werden") { kind = "load" }
        else if message.label.hasPrefix("Entwurf konnte nicht vorgemerkt werden") { kind = "stage" }
        else { kind = "other" }
        return "Datei=\(code) Editor=\(kind)"
    }

    @MainActor
    private func closeFailure(in app: XCUIApplication) -> String {
        viewportEvidence("PR02-FIX04-Schliessen", in: app)
        let close = app.buttons["rating.editor.close"].firstMatch
        let message = "TMC-FIX04 Schließen · \(checkpoint(in: app)) aktiv=\(close.exists && close.isEnabled) "
            + "bedienbar=\(close.exists && close.isHittable) Tastatur=\(app.keyboards.firstMatch.exists) "
            + "Entwurf=\(app.staticTexts["rating.draft.status"].exists) "
            + "Editorfehler=\(app.staticTexts["rating.editor.error"].exists) "
            + "Navigation=\(app.buttons["shell.rating.retryNavigation"].exists)"
        print(message)
        return message
    }
}
