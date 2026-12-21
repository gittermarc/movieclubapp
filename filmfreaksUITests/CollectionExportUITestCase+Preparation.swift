#if targetEnvironment(simulator)
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func cancellationAndFreshOpening() {
        let app = launchExport(arguments: ["-shell-ui-export-hold"])
        pressExport("movies.watched", in: app)
        pressExport("full", in: app)
        assertChoice("movies.watched", in: app)
        pressExport("prepare", in: app)
        waitLabel("shell.fixture.export.held", equals: "held", in: app)
        waitLabel("export.status", equals: "Die Datei wird vorbereitet.", in: app)
        assertNoPreview(in: app)
        pressExport("cancel", in: app)
        waitLabel("export.status", equals: "Die Vorbereitung wurde abgebrochen.", in: app)
        XCTAssertTrue(app.staticTexts["shell.fixture.export.held"].waitForNonExistence(timeout: 8))
        assertNoPreview(in: app)

        pressExport("retry", in: app)
        assertPreview(in: app, scope: "Alle Clubbewertungen",
                      fields: "Namen der Bewertenden, Vollständige Kommentare",
                      backlog: 0, rated: 9, ratings: 19)
        backToSettings(in: app)
        openExportRow(in: app)
        assertSafeExport(in: app)
    }

    func noProfileAndEmptySelection() {
        let app = launchExport(arguments: ["-shell-ui-export-no-profile"])
        assertSafeExport(in: app, profile: false)
        pressExport("movies.backlog", in: app)
        assertChoice("movies.backlog", in: app)
        XCTAssertFalse(app.buttons["export.locations"].isEnabled)
        pressExport("prepare", in: app)
        waitLabel("export.status", equals: "Für diese Auswahl gibt es keine Filme.", in: app)
        assertNoPreview(in: app)

        pressExport("movies.watched", in: app)
        XCTAssertFalse(app.buttons["export.ratings.mine"].isEnabled)
        pressExport("ratings.all", in: app)
        assertChoice("ratings.all", in: app)
        assertExtras(names: false, comments: false, locations: false, in: app)
        pressExport("prepare", in: app)
        assertPreview(in: app, scope: "Alle Clubbewertungen", backlog: 0, rated: 9, ratings: 19)
    }
}
#endif
