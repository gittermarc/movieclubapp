#if targetEnvironment(simulator)
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func searchAndRestrictClubCSVAfterCancellation() {
        let app = launchLocalExport("restrict-csv", search: true)
        assertSafeExport(in: app)
        prepareFullExport(in: app, separator: "semicolon")
        let complete = assertFullPreview(in: app, csv: "CSV · Semikolon")
        submitLocalExport(in: app, includesBacklogRatings: true)
        waitLabel("export.share.status", equals: "Übergabe abgebrochen.", in: app)
        assertLocalReceipt("cancelled 1 1", in: app)
        XCTAssertEqual(assertFullPreview(in: app, csv: "CSV · Semikolon"), complete)

        pressExport("edit", in: app)
        assertChoice("backlog.include", in: app)
        assertExtras(names: true, comments: true, locations: true, in: app)
        assertNoPreview(in: app)
        XCTAssertFalse(app.buttons["export.share"].exists)
        XCTAssertFalse(app.staticTexts["export.share.status"].exists)
        for id in ["backlog.exclude", "names", "comments", "locations"] {
            pressExport(id, in: app)
        }
        assertChoice("backlog.exclude", in: app)
        assertChoice("ratings.all", in: app)
        assertChoice("format.semicolon", in: app)
        assertExtras(names: false, comments: false, locations: false, in: app)
        pressExport("prepare", in: app)

        // Same 22 rows. The new file must omit the hidden contribution and
        // all optional fields, but keep both watched text-only contributions.
        let restricted = assertPreview(in: app, format: "CSV · Semikolon", scope: "Alle Clubbewertungen",
                                       rated: 9, ratings: 19, rows: 22)
        XCTAssertLessThan(restricted, complete)
        submitLocalExport(in: app, includesBacklogRatings: false, previousReceipt: "cancelled 1 1")
        assertDeliveryFinished(in: app, attempts: 2)
    }

    func switchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup() {
        let app = launchLocalExport("group-b")
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        XCTAssertFalse(identity.isEmpty)
        assertSafeExport(in: app)
        prepareFullExport(in: app)
        assertFullPreview(in: app)
        XCTAssertTrue(app.buttons["export.share"].exists)
        assertLocalReceipt("idle 0 0", in: app)

        fixtureAction("group", in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "0", in: app)
        assertSingleSettings(in: app)
        XCTAssertTrue(app.scrollViews["export.scroll"].waitForNonExistence(timeout: 5))
        assertNoPreview(in: app)
        XCTAssertFalse(app.buttons["export.share"].exists)
        assertLocalReceipt("idle 0 0", in: app)

        let group = "Shell-Gruppe B"
        openExportRow(in: app)
        assertSafeExport(in: app, group: group)
        prepareFullExport(in: app)
        assertPreview(in: app, scope: "Alle Clubbewertungen",
                      fields: "Namen der Bewertenden, Vollständige Kommentare, Sichtungsorte",
                      watched: 1, backlog: 1, rated: 2, ratings: 2)
        submitLocalExport(in: app, includesBacklogRatings: true)
        assertDeliveryFinished(in: app, group: group)

        backToSettings(in: app)
        openExportRow(in: app)
        assertSafeExport(in: app, group: group)
        XCTAssertFalse(app.buttons["export.share"].exists)
        XCTAssertFalse(app.staticTexts["export.share.status"].exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
        assertLocalReceipt("verified 1 1", in: app)
    }
}
#endif
