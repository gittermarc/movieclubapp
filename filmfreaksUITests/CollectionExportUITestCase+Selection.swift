#if targetEnvironment(simulator)
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func searchAndSafeJSON() {
        let app = launchExport(search: true)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        assertSafeExport(in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        pressExport("prepare", in: app)
        assertPreview(in: app)
        pressExport("edit", in: app)
        assertSafeExport(in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    func completeClubCSVAndBacklogConsent() {
        let app = launchExport()
        let shortcut = app.buttons["export.full"]
        XCTAssertEqual(shortcut.label, "Alle Clubbewertungen mit Namen und Kommentaren")
        pressExport("full", in: app)
        assertChoice("movies.both", in: app)
        assertChoice("ratings.all", in: app)
        assertChoice("format.json", in: app)
        assertExtras(names: true, comments: true, locations: false, in: app)
        assertChoice("backlog.include", selected: false, in: app)
        assertChoice("backlog.exclude", selected: false, in: app)
        XCTAssertFalse(app.buttons["export.prepare"].isEnabled)
        assertNoPreview(in: app)

        pressExport("backlog.include", in: app)
        assertChoice("backlog.include", in: app)
        pressExport("locations", in: app)
        assertExtras(names: true, comments: true, locations: true, in: app)
        pressExport("format.semicolon", in: app)
        pressExport("prepare", in: app)
        let complete = assertPreview(in: app, format: "CSV · Semikolon", scope: "Alle Clubbewertungen",
                                    fields: "Namen der Bewertenden, Vollständige Kommentare, Sichtungsorte",
                                    rated: 10, ratings: 20, rows: 22, markers: 1)

        // Excluding the hidden entry leaves both text-only watched contributions as rows.
        pressExport("edit", in: app)
        assertChoice("format.semicolon", in: app)
        assertNoPreview(in: app)
        pressExport("backlog.exclude", in: app)
        assertChoice("backlog.exclude", in: app)
        pressExport("comments", in: app)
        assertExtras(names: true, comments: false, locations: true, in: app)
        pressExport("prepare", in: app)
        let reduced = assertPreview(in: app, format: "CSV · Semikolon", scope: "Alle Clubbewertungen",
                                   fields: "Namen der Bewertenden, Sichtungsorte",
                                   rated: 9, ratings: 19, rows: 22, markers: 1)
        XCTAssertLessThan(reduced, complete)

        fixtureAction("profile", in: app)
        XCTAssertTrue(app.buttons["export.reset"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["export.preview.filename"].waitForNonExistence(timeout: 5))
        assertNoPreview(in: app)
        pressExport("reset", in: app)
        assertSafeExport(in: app)
    }

    func personalSelectionAndSecondDialect() {
        let app = launchExport()
        pressExport("movies.watched", in: app)
        pressExport("ratings.mine", in: app)
        assertChoice("ratings.mine", in: app)
        XCTAssertFalse(app.buttons["export.backlog.include"].exists)
        pressExport("names", in: app)
        assertExtras(names: true, comments: false, locations: false, in: app)
        pressExport("format.comma", in: app)
        pressExport("prepare", in: app)
        assertPreview(in: app, format: "CSV · Komma", scope: "Nur meine Bewertungen",
                      fields: "Namen der Bewertenden", backlog: 0, rated: 8, ratings: 9, rows: 11)

        leaveSettings(in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
        selectTab("Einstellungen", rawValue: "settings", in: app)
        assertExportDestination(in: app)
        assertSafeExport(in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "0", in: app)
        assertSingleSettings(in: app)
        XCTAssertTrue(app.scrollViews["export.scroll"].waitForNonExistence(timeout: 5))
    }
}
#endif
