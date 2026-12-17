import XCTest

final class AppShellRefreshRecoveryUITests: AppShellRefreshUITestCase {
    @MainActor
    func testOpeningSettingsAndItsDetailsDoesNotStartAnotherRefresh() {
        let app = launchRefresh()
        waitLabel("shell.fixture.refresh.status", equals: "succeeded", in: app)
        let discoveryCount = app.staticTexts["shell.fixture.refresh.discoveryCount"].label
        let completedCount = app.staticTexts["shell.fixture.refresh.completedCount"].label
        openDirectSettings(in: app)
        openSyncDetails(in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.refresh.discoveryCount"].label, discoveryCount)
        XCTAssertEqual(app.staticTexts["shell.fixture.refresh.completedCount"].label, completedCount)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testOfflineColdStartPreservesGroupAndProfileAndReconnectCompletesInSameRun() {
        let app = launchRefresh("offline")
        waitForStartupFailure(in: app)
        let group = app.staticTexts["shell.fixture.groupID"].label
        let profile = app.staticTexts["shell.fixture.profileName"].label
        XCTAssertEqual(group, "87F741F2-01DA-4652-86D9-77B887144511")
        XCTAssertNotEqual(profile, "Kein Profil")
        openDirectSettings(in: app)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        leaveSettings(in: app)
        fixtureAction("refresh.reconnect", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        waitLabel("shell.fixture.refresh.status", equals: "succeeded", in: app)
        waitLabel("shell.fixture.groupID", equals: group, in: app)
        waitLabel("shell.fixture.profileName", equals: profile, in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testUnresolvedAccountCanRecoverWithoutClearingStoredSelection() {
        let app = launchRefresh("account-unresolved")
        waitForStartupFailure(in: app)
        let group = app.staticTexts["shell.fixture.groupID"].label
        fixtureAction("refresh.accountReady", in: app)
        waitLabel("shell.fixture.refresh.status", equals: "succeeded", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        waitLabel("shell.fixture.groupID", equals: group, in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testSettingsRetryIsBusyUntilTheActualDomainReadCompletes() {
        let app = launchRefresh()
        waitLabel("shell.fixture.refresh.status", equals: "succeeded", in: app)
        fixtureAction("refresh.hold", in: app)
        openDirectSettings(in: app)
        openSyncDetails(in: app)
        let retry = app.buttons["settings.sync.retry"]
        reveal(retry, in: app)
        XCTAssertTrue(retry.isEnabled)
        retry.tap()
        let busy = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: retry)
        XCTAssertEqual(XCTWaiter.wait(for: [busy], timeout: 5), .completed)
        let releases = app.buttons.matching(identifier: "shell.fixture.refresh.releasePresented")
        XCTAssertEqual(releases.count, 1)
        let release = app.buttons["shell.fixture.refresh.releasePresented"]
        XCTAssertTrue(release.isHittable)
        release.tap()
        let completed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: retry)
        XCTAssertEqual(XCTWaiter.wait(for: [completed], timeout: 8), .completed)
        leaveSettings(in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "2", in: app)
        waitLabel("shell.fixture.refresh.retryRatingsCount", equals: "1", in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testPullToRefreshWaitsForHeldReadAndPreservesTabAndProfile() {
        let app = launchRefresh()
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        let profile = app.staticTexts["shell.fixture.profileName"].label
        fixtureAction("refresh.hold", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.refresh.completedPullCount"].label, "0")
        pullClub(in: app)
        waitLabel("shell.fixture.refresh.activeReads", equals: "1", in: app)
        let count = app.staticTexts["shell.fixture.refresh.completedPullCount"]
        let status = app.staticTexts["shell.fixture.refresh.status"].label
        let discoveries = app.staticTexts["shell.fixture.refresh.discoveryCount"].label
        let domains = app.staticTexts["shell.fixture.refresh.completedCount"].label
        print("TMC-PR02-FIX10 Angehaltener Lesevorgang · Pull-Zähler=\(count.label) "
            + "Status=\(status) Discovery=\(discoveries) Abschlüsse=\(domains)")
        waitLabel("shell.fixture.refresh.completedPullCount", equals: "0", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        fixtureAction("refresh.release", in: app)
        waitLabel("shell.fixture.refresh.completedPullCount", equals: "1", in: app)
        waitLabel("shell.fixture.refresh.completedCount", equals: "2", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        waitLabel("shell.fixture.profileName", equals: profile, in: app)
        assertNoParallelReads(in: app)
    }
}
