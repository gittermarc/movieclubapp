import XCTest

final class AppShellSettingsAccessUITests: AppShellSettingsUITestCase {
    @MainActor
    func testSettingsTabFromEveryOtherTabKeepsTheSameStoresAndReturnState() {
        let app = launchShell()
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        for _ in 0..<2 {
            for (title, rawValue) in [("Club", "club"), ("Filme", "movies"),
                                      ("Entdecken", "discover"), ("Statistik", "stats")] {
                selectTab(title, rawValue: rawValue, in: app)
                openDirectSettings(in: app)
                leaveSettings(in: app, returningTo: rawValue)
                waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
                XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
            }
        }
    }

    @MainActor
    func testSettingsRetainsLibraryQueryMovieSelectionAndDiscoverySearch() {
        let app = launchShell()
        selectTab("Filme", rawValue: "movies", in: app)
        let collectionSearch = app.textFields["In Gesehen suchen"]
        XCTAssertTrue(collectionSearch.waitForExistence(timeout: 5))
        collectionSearch.tap()
        collectionSearch.typeText("Lokaler")
        if app.buttons["Abbrechen"].exists { app.buttons["Abbrechen"].tap() }
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        XCTAssertEqual(collectionSearch.value as? String, "Lokaler")

        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)

        selectTab("Entdecken", rawValue: "discover", in: app)
        let discoverySearch = app.textFields["Filmtitel suchen…"]
        XCTAssertTrue(discoverySearch.waitForExistence(timeout: 5))
        discoverySearch.tap()
        discoverySearch.typeText("Shell Einstellungen\n")
        XCTAssertTrue(app.staticTexts["Lokaler Suchtreffer"].waitForExistence(timeout: 5))
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "discover")
        XCTAssertEqual(discoverySearch.value as? String, "Shell Einstellungen")
        XCTAssertTrue(app.staticTexts["Lokaler Suchtreffer"].exists)
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
    }

    @MainActor
    func testSettingsFromClubAndStatisticsDestinationsReturnsToTheSameNavigationDepth() {
        let app = launchShell()
        for (destination, title) in [("Kalender", "Kalender"), ("Roulette", "Filmroulette"),
                                     ("Aktivität", "Aktivität"), ("Timeline", "Timeline"), ("Ziele", "Ziele")] {
            openGlobalDestination(destination, navigationTitle: title, in: app)
            let tab = app.staticTexts["shell.fixture.selectedTab"].label
            let clubDepth = app.staticTexts["shell.fixture.clubPathCount"].label
            let statsDepth = app.staticTexts["shell.fixture.statsPathCount"].label
            openDirectSettings(in: app)
            leaveSettings(in: app, returningTo: tab)
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
            waitLabel("shell.fixture.selectedTab", equals: tab, in: app)
            waitLabel("shell.fixture.clubPathCount", equals: clubDepth, in: app)
            waitLabel("shell.fixture.statsPathCount", equals: statsDepth, in: app)
        }
    }

    @MainActor
    func testSettingsShowsTheCompleteExistingStoreErrorsAndTheCurrentGroup() {
        let app = launchShell(arguments: ["-shell-ui-settings-errors"])
        openDirectSettings(in: app)
        let summary = app.buttons["settings.sync.details"]
        reveal(summary, in: app)
        XCTAssertTrue(summary.label.contains("Sync-Problem"))
        XCTAssertTrue(summary.label.contains("Ausstehende Änderungen: 2"))
        XCTAssertFalse(app.staticTexts["settings.sync.error"].exists)
        openSyncDetails(in: app)
        let group = app.staticTexts["settings.sync.group"]
        XCTAssertTrue(group.waitForExistence(timeout: 5))
        XCTAssertEqual(group.label, "Aktuelle Gruppe: Shell-Gruppe A")
        XCTAssertEqual(app.staticTexts["settings.sync.groupID"].label, "Gruppen-ID: shell-ui-group-a")
        let error = app.staticTexts["settings.sync.error"]
        reveal(error, in: app)
        let expected = [
            "Letzter Sync-Fehler: Sammlung: isolierter Testfehler.",
            "Routingdetails der aktuellen Gruppe.",
            "Netzwerkdetails des letzten Abrufs.",
            "Letzte Zeile des Sammlungsfehlers.",
            "Mitglieder: isolierter Testfehler.",
            "Letzte Zeile des Mitgliederfehlers."
        ].joined(separator: "\n")
        XCTAssertEqual(error.label, expected)
        // Six explicit source lines must be laid out, not truncated to the former three-line row.
        XCTAssertGreaterThan(error.frame.height, 70)
        leaveSettings(in: app)
    }
}
