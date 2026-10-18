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
        launchShell(arguments: ["-shell-ui-group-discovery", scenario] + arguments)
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
        done.tap()
        XCTAssertTrue(app.navigationBars["Gruppen"].waitForNonExistence(timeout: 8), file: file, line: line)
    }

    @MainActor
    func assertDiscoveryStatus(_ title: String, prefix: String = "groups.discovery",
                               in app: XCUIApplication,
                               file: StaticString = #filePath, line: UInt = #line) {
        let status = app.staticTexts["\(prefix).status"]
        reveal(status, in: app)
        waitLabel("\(prefix).status", equals: title, in: app, file: file, line: line)
    }

    @MainActor
    func assertCloudAction(_ action: String, groupID: String, enabled: Bool,
                           in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["groups.discovery.\(action).\(groupID)"]
        reveal(button, in: app)
        XCTAssertEqual(button.isEnabled, enabled, file: file, line: line)
    }
}
