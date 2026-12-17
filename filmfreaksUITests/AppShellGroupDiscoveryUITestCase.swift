import XCTest

/// All discovery scenarios run the production GroupSettingsView and SettingsView.
class AppShellGroupDiscoveryUITestCase: AppShellSettingsUITestCase {
    let ownedGroupID = "87F741F2-01DA-4652-86D9-77B887144511"
    let sharedGroupID = "F8CE2D18-0688-442A-8AB6-23FDD71D5912"
    let groupError = [
        "Isolierter Gruppentest: Verbindung zu iCloud unterbrochen.",
        "Die vorhandene Gruppenauswahl bleibt gespeichert.",
        "Dieser vollständige Gruppenfehler gehört nicht zum Film- oder Mitgliederstatus."
    ].joined(separator: "\n")

    @MainActor
    func launchDiscovery(_ scenario: String, arguments: [String] = []) -> XCUIApplication {
        print("TMC-PR02-FIX05 Gruppen Szenario=\(scenario)")
        return launchShell(arguments: ["-shell-ui-group-discovery", scenario] + arguments)
    }

    @MainActor
    func openGroups(in app: XCUIApplication,
                    file: StaticString = #filePath, line: UInt = #line) {
        openGlobalMenu(in: app)
        let groups = app.buttons["shell.global.groups"]
        XCTAssertTrue(groups.waitForExistence(timeout: 5), file: file, line: line)
        groups.tap()
        XCTAssertTrue(app.navigationBars["Gruppen"].waitForExistence(timeout: 8), file: file, line: line)
    }

    @MainActor
    func closeGroups(in app: XCUIApplication,
                     file: StaticString = #filePath, line: UInt = #line) {
        let done = app.navigationBars["Gruppen"].buttons["Fertig"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), file: file, line: line)
        print("TMC-PR02-FIX05 Gruppen Fertig vor Tap")
        done.tap()
        print("TMC-PR02-FIX05 Gruppen Fertig nach Tap")
        XCTAssertTrue(app.navigationBars["Gruppen"].waitForNonExistence(timeout: 8), file: file, line: line)
    }

    @MainActor
    func revealGroupItem(_ element: XCUIElement, in app: XCUIApplication,
                         file: StaticString = #filePath, line: UInt = #line) {
        // Use the same clear margin as AcceptanceGroupOverviewUITests. Keep
        // the original twelve-gesture budget for the discovery scenarios.
        revealForMeasurement(element, scroll: app.scrollViews["groups.scroll"],
                             below: app.navigationBars["Gruppen"], in: app,
                             attempts: 12, file: file, line: line)
    }

    @MainActor
    func assertDiscoveryStatus(_ title: String, prefix: String = "groups.discovery",
                               in app: XCUIApplication,
                               file: StaticString = #filePath, line: UInt = #line) {
        let status = app.staticTexts["\(prefix).status"]
        if prefix == "groups.discovery" {
            revealGroupItem(status, in: app, file: file, line: line)
        } else {
            reveal(status, in: app)
        }
        waitLabel("\(prefix).status", equals: title, in: app, file: file, line: line)
    }

    @MainActor
    func assertCloudAction(_ action: String, groupID: String, enabled: Bool,
                           in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["groups.discovery.\(action).\(groupID)"]
        revealGroupItem(button, in: app, file: file, line: line)
        XCTAssertEqual(button.isEnabled, enabled, file: file, line: line)
    }
}
