import XCTest

final class AppLaunchSelectionUITests: AppShellUITestCase {
    @MainActor
    func testRealShellRestoresGroupAndProfileWhenPreferencesDisappear() {
        let app = launchShell(arguments: ["-shell-ui-launch-selection", "-shell-ui-quickstart"])
        let welcome = app.navigationBars["Willkommen"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 8))
        app.buttons["Überspringen"].tap()
        XCTAssertTrue(welcome.waitForNonExistence(timeout: 5))
        waitLabel("shell.fixture.groupID", equals: "local", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)

        app.terminate()
        app.launchArguments.append("-shell-ui-missing-preferences")
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        XCTAssertFalse(welcome.exists)
    }
}
