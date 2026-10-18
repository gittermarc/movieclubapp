import XCTest

final class AppShellNavigationUITests: AppShellUITestCase {
    @MainActor
    func testFourRealAreasRetainDiscoveryAndMovieDetailAcrossRepeatedTabChanges() {
        let app = launchShell()
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        XCTAssertTrue(app.buttons["shell.club.calendar"].waitForExistence(timeout: 8))

        selectTab("Filme", rawValue: "movies", in: app)
        XCTAssertTrue(app.buttons["content.controls.filterSort"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "content.context.group").count, 1)
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        XCTAssertTrue(app.buttons["rating.editor.open"].waitForExistence(timeout: 5))

        selectTab("Entdecken", rawValue: "discover", in: app)
        let search = app.textFields["Filmtitel suchen…"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Shell Suche\n")
        XCTAssertTrue(app.staticTexts["Lokaler Suchtreffer"].waitForExistence(timeout: 5))

        for _ in 0..<3 {
            selectTab("Statistik", rawValue: "stats", in: app)
            XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 5))
            selectTab("Club", rawValue: "club", in: app)
            selectTab("Filme", rawValue: "movies", in: app)
            XCTAssertTrue(app.buttons["rating.editor.open"].waitForExistence(timeout: 5))
            waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
            selectTab("Entdecken", rawValue: "discover", in: app)
            XCTAssertEqual(search.value as? String, "Shell Suche")
            XCTAssertTrue(app.staticTexts["Lokaler Suchtreffer"].exists)
        }
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    @MainActor
    func testExistingFeatureEntrancesAndGlobalSettingsFromEveryArea() {
        let app = launchShell()
        XCTAssertTrue(app.buttons["shell.club.calendar"].waitForExistence(timeout: 8))
        app.buttons["shell.club.calendar"].tap()
        XCTAssertTrue(app.navigationBars["Kalender"].waitForExistence(timeout: 5))
        openGlobalDestination("Roulette", navigationTitle: "Filmroulette", in: app)
        openGlobalDestination("Aktivität", navigationTitle: "Aktivität", in: app)
        openGlobalDestination("Timeline", navigationTitle: "Timeline", in: app)
        openGlobalDestination("Ziele", navigationTitle: "Ziele", in: app)
        openGlobalDestination("Statistikübersicht", navigationTitle: "Statistiken", in: app)
        openGlobalDestination("Geschmack & Dynamik", navigationTitle: "Statistiken", in: app)

        for (title, identity) in [("Club", "club"), ("Filme", "movies"), ("Entdecken", "discover"), ("Statistik", "stats")] {
            selectTab(title, rawValue: identity, in: app)
            XCTAssertTrue(app.buttons["content.context.group"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["content.context.member"].exists)
            XCTAssertTrue(app.buttons["content.context.activity"].exists)
            openGlobalMenu(in: app)
            XCTAssertTrue(app.buttons["shell.global.groups"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["shell.global.members"].exists)
            app.buttons["shell.global.settings.menu"].tap()
            XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 5))
            app.buttons["Schließen"].firstMatch.tap()
            XCTAssertTrue(app.navigationBars["Einstellungen"].waitForNonExistence(timeout: 5))
        }
    }

    @MainActor
    func testGroupABAInvalidatesDetailAndDiscoveryWhileSelectedSectionAndProfileProjectionRemainCurrent() {
        let app = launchShell()
        selectTab("Filme", rawValue: "movies", in: app)
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        let firstActivation = app.staticTexts["shell.fixture.activationID"].label
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "0", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        XCTAssertNotEqual(app.staticTexts["shell.fixture.activationID"].label, firstActivation)
        waitLabel("shell.fixture.moviePathCount", equals: "0", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        XCTAssertTrue(app.buttons["content.context.member"].label.contains("Shell-Profil Zwei"))
    }
}
