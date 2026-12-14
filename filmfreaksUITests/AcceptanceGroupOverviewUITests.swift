import XCTest

final class AcceptanceGroupOverviewUITests: AppShellGroupDiscoveryUITestCase {
    @MainActor
    func testMaximumTextStacksNamesAndMembersAndAllowsSwitchingToTheVerifiedGroup() {
        let app = launchDiscovery("accessible-groups", arguments: ["-club-home-avatars", "success"])
        waitLabel("shell.fixture.groupID", equals: ownedGroupID, in: app)
        let activation = app.staticTexts["shell.fixture.activationID"].label
        openGroups(in: app)
        let scroll = app.scrollViews["groups.scroll"]
        let header = app.navigationBars["Gruppen"]
        let active = app.staticTexts["groups.active.name"]
        let sharedName = "Gemeinsame Filmrunde am Mittwoch für unsere Nachbarn und ihre Freunde im Westen"
        revealForMeasurement(active, scroll: scroll, below: header, in: app)
        XCTAssertEqual(active.label, "Filmkreis am alten Kino für alle Freunde der langen Samstagabende im Herbst")
        XCTAssertGreaterThan(active.frame.height, 100)

        let badge = app.staticTexts["groups.active.badge"]
        revealForMeasurement(badge, scroll: scroll, below: header, in: app)
        waitLabel("groups.active.badge", equals: "Eigene Gruppe", in: app)
        let members = app.staticTexts["groups.active.members"]
        revealForMeasurement(members, scroll: scroll, below: header, in: app)
        XCTAssertEqual(members.label, "2 Mitglieder")
        let avatars = app.descendants(matching: .any).matching(identifier: "groups.active.avatars")
        XCTAssertEqual(avatars.count, 1)
        XCTAssertEqual(avatars.firstMatch.label, "Mitglieder: Shell-Profil Eins, Shell-Profil Zwei")
        XCTAssertGreaterThan(avatars.firstMatch.frame.height, 0)
        XCTAssertLessThanOrEqual(avatars.firstMatch.frame.maxY, members.frame.minY + 1)

        for id in ["groups.active.share", "groups.active.local"] {
            let action = app.buttons[id]
            revealForMeasurement(action, scroll: scroll, below: header, in: app)
            XCTAssertTrue(action.isEnabled)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        let shared = app.staticTexts["groups.discovery.name.\(sharedGroupID)"]
        revealForMeasurement(shared, scroll: scroll, below: header, in: app)
        XCTAssertEqual(shared.label, sharedName)
        XCTAssertGreaterThan(shared.frame.height, 90)
        let sharedBadge = app.staticTexts["groups.discovery.badge.\(sharedGroupID)"]
        revealForMeasurement(sharedBadge, scroll: scroll, below: header, in: app)
        XCTAssertEqual(sharedBadge.label, "Geteilte Gruppe")
        let change = app.buttons["groups.discovery.switch.\(sharedGroupID)"]
        revealForMeasurement(change, scroll: scroll, below: header, in: app)
        XCTAssertTrue(header.exists)
        XCTAssertEqual(change.label, "Wechseln")
        XCTAssertTrue(change.isEnabled)
        XCTAssertGreaterThanOrEqual(change.frame.height, 44)
        XCTAssertGreaterThanOrEqual(change.frame.width, 44)
        change.tap()
        XCTAssertTrue(header.waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.groupID", equals: sharedGroupID, in: app)
        XCTAssertNotEqual(app.staticTexts["shell.fixture.activationID"].label, activation)
        openGroups(in: app)
        waitLabel("groups.active.name", equals: sharedName, in: app)
        XCTAssertFalse(app.buttons["groups.active.share"].exists)
        closeGroups(in: app)
    }
}
