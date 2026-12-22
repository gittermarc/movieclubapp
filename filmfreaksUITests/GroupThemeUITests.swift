import XCTest

final class GroupThemeUITests: AppShellGroupDiscoveryUITestCase {
    @MainActor
    func testBothCinemaThemesKeepGroupRightsAndSwitchOnlyToVerifiedProfiles() {
        for theme in ["redCarpet", "driveIn"] {
            let app = launchDiscovery("partial-shared", arguments: ["-shell-ui-settings-theme", theme])
            defer { app.terminate() }
            XCTAssertEqual(app.staticTexts["shell.fixture.ready"].value as? String, theme)
            waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
            let original = app.staticTexts["shell.fixture.activationID"].label
            openGroups(in: app)
            assertDiscoveryStatus("Gruppen teilweise geprüft", in: app)
            waitLabel("groups.active.badge", equals: "Zuletzt bekannt", in: app)
            XCTAssertFalse(app.buttons["groups.active.share"].exists)
            assertCloudAction("share", groupID: ownedGroupID, enabled: false, in: app)
            assertCloudAction("switch", groupID: sharedGroupID, enabled: true, in: app)
            let change = app.buttons["groups.discovery.switch.\(sharedGroupID)"]
            XCTAssertGreaterThanOrEqual(change.frame.height, 44)
            XCTAssertTrue(change.isHittable)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "TMC-THEMES-PR11-Gruppen-\(theme)"
            attachment.lifetime = .keepAlways
            add(attachment)
            change.tap()
            XCTAssertTrue(app.navigationBars["Gruppen"].waitForNonExistence(timeout: 8))
            waitLabel("shell.fixture.groupID", equals: sharedGroupID, in: app)
            XCTAssertNotEqual(app.staticTexts["shell.fixture.activationID"].label, original)
        }
    }
}
