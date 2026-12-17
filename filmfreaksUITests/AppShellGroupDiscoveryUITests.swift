import XCTest

final class AppShellGroupDiscoveryUITests: AppShellGroupDiscoveryUITestCase {
    @MainActor
    func testSettingsShowsUncheckedGroupsWithoutStartingASecondRefresh() {
        let app = launchDiscovery("offline")
        openDirectSettings(in: app)
        let summary = app.buttons["settings.discovery.details"]
        reveal(summary, in: app)
        XCTAssertTrue(summary.label.contains("Gruppen noch nicht geprüft"))
        openSyncDetails(in: app, viaGroups: true)
        assertDiscoveryStatus("Gruppen noch nicht geprüft", prefix: "settings.discovery", in: app)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        leaveSettings(in: app)
        waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
    }

    @MainActor
    func testInFlightGroupCheckKeepsCachedGroupAndNeverShowsConfirmedEmpty() {
        let app = launchDiscovery("loading")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppen werden geprüft", in: app)
        XCTAssertFalse(app.buttons["groups.discovery.retry"].isEnabled)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: false, in: app)
        XCTAssertTrue(app.staticTexts["Prüfgruppe Eigene"].firstMatch.exists)
    }

    @MainActor
    func testOnlySuccessfulCompleteEmptyCheckShowsNoCloudGroups() {
        let app = launchDiscovery("empty")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppen geprüft", in: app)
        let empty = app.staticTexts["Noch keine Cloud-Gruppen"]
        revealGroupItem(empty, in: app)
        XCTAssertTrue(empty.exists)
        XCTAssertFalse(app.staticTexts["Prüfgruppe Eigene"].exists)
        XCTAssertFalse(app.staticTexts["Prüfgruppe Geteilte"].exists)
        closeGroups(in: app)
        waitLabel("shell.fixture.groupID", equals: "local", in: app)
    }

    @MainActor
    func testOfflineCheckPreservesCachedGroupsAndSelectionWithoutCloudPermission() {
        let app = launchDiscovery("offline")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppenprüfung fehlgeschlagen", in: app)
        let problem = app.staticTexts["groups.discovery.problem.0"]
        revealGroupItem(problem, in: app)
        XCTAssertEqual(problem.label, groupError)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: false, in: app)
        XCTAssertTrue(app.staticTexts["Zuletzt bekannt"].firstMatch.exists)
        assertCloudAction("options", groupID: ownedGroupID, enabled: false, in: app)
        assertCloudAction("switch", groupID: sharedGroupID, enabled: false, in: app)
        closeGroups(in: app)
        waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.submittedRatingCount"].label, "0")
    }

    @MainActor
    func testPrivateSuccessRemainsUsableWhenSharedScopeFails() {
        let app = launchDiscovery("partial-private")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppen teilweise geprüft", in: app)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: true, in: app)
        assertCloudAction("switch", groupID: sharedGroupID, enabled: false, in: app)
    }

    @MainActor
    func testSharedSuccessRemainsUsableWhenPrivateScopeFails() {
        let app = launchDiscovery("partial-shared")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppen teilweise geprüft", in: app)
        XCTAssertFalse(app.staticTexts["Noch keine Cloud-Gruppen"].exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: false, in: app)
        assertCloudAction("switch", groupID: sharedGroupID, enabled: true, in: app)
        assertCloudAction("options", groupID: sharedGroupID, enabled: true, in: app)
    }

    @MainActor
    func testConfirmedUnavailableGroupCannotBeSharedDeletedOrActivated() {
        let app = launchDiscovery("unavailable")
        openGroups(in: app)
        let unavailable = app.staticTexts["Nicht verfügbar"].firstMatch
        revealGroupItem(unavailable, in: app)
        XCTAssertTrue(unavailable.exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: false, in: app)
        assertCloudAction("options", groupID: ownedGroupID, enabled: false, in: app)
        assertCloudAction("switch", groupID: sharedGroupID, enabled: false, in: app)
        assertCloudAction("options", groupID: sharedGroupID, enabled: false, in: app)
        closeGroups(in: app)
        waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
    }

    @MainActor
    func testRetryPerformsRealReaderRefreshAndEnablesVerifiedCloudActions() {
        let app = launchDiscovery("retry")
        openGroups(in: app)
        assertDiscoveryStatus("Gruppenprüfung fehlgeschlagen", in: app)
        let retry = app.buttons["groups.discovery.retry"]
        revealGroupItem(retry, in: app)
        XCTAssertTrue(retry.isEnabled)
        retry.tap()
        assertDiscoveryStatus("Gruppen geprüft", in: app)
        XCTAssertFalse(app.staticTexts["groups.discovery.problem.0"].exists)
        assertCloudAction("share", groupID: ownedGroupID, enabled: true, in: app)
        assertCloudAction("switch", groupID: sharedGroupID, enabled: true, in: app)
        closeGroups(in: app)
        waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
    }

    @MainActor
    func testSettingsSeparatesCompleteGroupErrorFromMovieAndMemberSyncErrors() {
        let app = launchDiscovery("offline", arguments: ["-shell-ui-settings-errors"])
        openGroups(in: app)
        assertDiscoveryStatus("Gruppenprüfung fehlgeschlagen", in: app)
        closeGroups(in: app)
        openDirectSettings(in: app)
        let summary = app.buttons["settings.discovery.details"]
        reveal(summary, in: app)
        XCTAssertTrue(summary.label.contains("Gruppenprüfung fehlgeschlagen"))
        openSyncDetails(in: app, viaGroups: true)
        XCTAssertEqual(app.staticTexts["settings.sync.groupID"].label, "Gruppen-ID: \(ownedGroupID)")
        let syncError = app.staticTexts["settings.sync.error"]
        reveal(syncError, in: app)
        XCTAssertTrue(syncError.label.contains("Sammlung: isolierter Testfehler."))
        XCTAssertTrue(syncError.label.contains("Letzte Zeile des Mitgliederfehlers."))
        XCTAssertFalse(syncError.label.contains("Isolierter Gruppentest"))
        let groupProblem = app.staticTexts["settings.discovery.problem.0"]
        reveal(groupProblem, in: app)
        XCTAssertEqual(groupProblem.label, groupError)
        XCTAssertGreaterThan(groupProblem.frame.height, 40)
    }
}
