import XCTest

/// Payload parser + local inbox + the production shell. No live push, CloudKit or TMDb.
final class AppShellPrecisePushUITests: AppShellUITestCase {
    private let movieID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    private let ratedMovieID = "53678330-A695-4141-A8AA-AB52404F08CA"
    private let backlogID = "5AD68207-8C90-4690-BD61-14A741EC5DCB"

    @MainActor
    func testMoviePayloadFromAnotherTabSelectsCurrentDetailExactlyOnce() {
        let app = launchPushShell(scenario: "movie")
        selectTab("Statistik", rawValue: "stats", in: app)
        fixtureAction("push", in: app)
        assertMovie(movieID, in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        for (title, tab) in [("Club", "club"), ("Entdecken", "discover"), ("Filme", "movies")] {
            selectTab(title, rawValue: tab, in: app)
        }
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
    }

    @MainActor
    func testRatingPayloadOpensExistingGroupRatingsAndNeverAnotherMembersEditor() {
        let app = launchPushShell(scenario: "rating")
        fixtureAction("push", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        XCTAssertTrue(app.navigationBars["Bewertungen"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["rating.flow.movieTitle"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Bereits bewerteter Shell-Film")
        XCTAssertFalse(app.textViews["rating.editor.comment"].exists)
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        assertMovie(ratedMovieID, in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testBacklogRatingPayloadUsesNormalDetailWithoutOpeningRatingEditor() {
        let app = launchPushShell(scenario: "backlog-rating")
        fixtureAction("push", in: app)
        assertMovie(backlogID, in: app)
        XCTAssertTrue(app.staticTexts["Lokaler Backlogfilm"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
    }

    @MainActor
    func testMovieNightPayloadOpensTheExistingEventDetailAfterLocalRefresh() {
        let app = launchPushShell(scenario: "event", arguments: ["-club-home-ui-test"])
        selectTab("Entdecken", rawValue: "discover", in: app)
        fixtureAction("push", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Isolierter Club-Termin 1"].exists)
        XCTAssertTrue(app.buttons["Dabei"].exists)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
    }

    @MainActor
    func testMissingInvalidAndRemovedTargetsUseFullActivity() {
        for scenario in ["missing-id", "invalid-id", "removed-movie", "removed-event"] {
            let app = launchPushShell(scenario: scenario)
            selectTab("Filme", rawValue: "movies", in: app)
            fixtureAction("push", in: app)
            waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
            if scenario == "removed-movie" || scenario == "removed-event" {
                let alert = ShellUnavailableAlert(in: app)
                let reason: ShellUnavailableAlert.Reason = scenario == "removed-movie"
                    ? .removedPushMovie : .removedPushEvent
                XCTAssertTrue(alert.dialog.waitForExistence(timeout: 8), scenario)
                XCTAssertTrue(alert.shows(reason), alert.mismatch(reason))
                alert.acknowledge()
            } else {
                XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 1), scenario)
            }
            XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 8), scenario)
            waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
            waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
            XCTAssertFalse(app.buttons["rating.editor.close"].exists)
            app.terminate()
        }
    }

    @MainActor
    func testUnknownAndDeniedUUIDGroupsShowFeedbackWithoutJoiningOrReadingOtherCache() {
        for group in ["unknown", "denied"] {
            let app = launchPushShell(scenario: "movie", arguments: ["-shell-ui-push-group", group])
            selectTab("Statistik", rawValue: "stats", in: app)
            fixtureAction("push", in: app)
            let alert = ShellUnavailableAlert(in: app)
            XCTAssertTrue(alert.dialog.waitForExistence(timeout: 8))
            let reason: ShellUnavailableAlert.Reason = group == "unknown" ? .unknownGroup : .deniedGroup
            XCTAssertTrue(alert.shows(reason), alert.mismatch(reason))
            alert.acknowledge()
            waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
            waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
            waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
            waitLabel("shell.fixture.pushRefreshCount", equals: "0", in: app)
            waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
            app.terminate()
        }
    }

    @MainActor
    func testValidOtherGroupIsResolvedAndRefreshedBeforeItsFilmOpens() {
        let app = launchPushShell(scenario: "movie", arguments: ["-shell-ui-push-group", "other",
                                                                "-shell-ui-hold-push-refresh"])
        selectTab("Statistik", rawValue: "stats", in: app)
        fixtureAction("push", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
        fixtureAction("push-refresh.release", in: app)
        assertMovie(movieID, in: app)
    }

    @MainActor
    func testPreciseColdStartMovieWaitsForReadinessAndQuickstartWithoutDuplicateDelivery() {
        let app = launchPushShell(scenario: "movie", arguments: ["-shell-ui-early-push",
            "-shell-ui-hold-ready", "-shell-ui-quickstart"])
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        fixtureAction("ready", in: app)
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(app.navigationBars["Willkommen"].waitForNonExistence(timeout: 8))
        assertMovie(movieID, in: app)
        waitLabel("shell.fixture.pushEnqueueCount", equals: "1", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
    }

    @MainActor
    func testDelayedRefreshAfterGroupABACannotOpenTheOldTargetAndCanBeRetriedExplicitly() {
        let app = launchPushShell(scenario: "movie", arguments: ["-shell-ui-hold-push-refresh"])
        selectTab("Statistik", rawValue: "stats", in: app)
        fixtureAction("push", in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "1", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        fixtureAction("push-refresh.release", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "1", in: app)
        let retry = app.buttons["shell.push.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8))
        retry.tap()
        assertMovie(movieID, in: app)
        waitLabel("shell.fixture.pushRefreshCount", equals: "2", in: app)
    }

    @MainActor
    private func launchPushShell(scenario: String, arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-shell-ui-push-scenario", scenario] + arguments)
    }

    @MainActor
    private func assertMovie(_ id: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: id, in: app)
        waitLabel("shell.fixture.pendingPushCount", equals: "0", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
    }
}
