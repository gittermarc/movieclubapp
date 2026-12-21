#if targetEnvironment(simulator)
import CoreGraphics
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func shareFullJSONAtMaximumText() {
        let app = launchLocalExport("club-json", largestText: true)
        let group = app.staticTexts["export.group"]
        reachExport(group, id: "group", in: app)
        XCTAssertGreaterThan(group.frame.height, 40)
        prepareFullExport(in: app)
        assertFullPreview(in: app)
        for id in ["preview.fields", "share.backlog", "share.notice"] {
            reachExport(app.staticTexts["export.\(id)"], id: id, in: app)
        }
        submitLocalExport(in: app, includesBacklogRatings: true)
        assertDeliveryFinished(in: app)
    }

    func shareFullSemicolonCSV() {
        let app = launchLocalExport("club-semicolon")
        prepareFullExport(in: app, separator: "semicolon")
        assertFullPreview(in: app, csv: "CSV · Semikolon")
        submitLocalExport(in: app, includesBacklogRatings: true)
        assertDeliveryFinished(in: app)
    }

    func shareFullCommaCSV() {
        let app = launchLocalExport("club-comma")
        prepareFullExport(in: app, separator: "comma")
        assertFullPreview(in: app, csv: "CSV · Komma")
        submitLocalExport(in: app, includesBacklogRatings: true)
        assertDeliveryFinished(in: app)
    }

    func shareMinimalAndReturn() {
        let app = launchLocalExport("minimal")
        assertSafeExport(in: app)
        pressExport("prepare", in: app)
        assertPreview(in: app)
        submitLocalExport(in: app, includesBacklogRatings: false)
        assertDeliveryFinished(in: app)
        backToSettings(in: app)
        openExportRow(in: app)
        assertSafeExport(in: app)
        XCTAssertFalse(app.buttons["export.share"].exists)
        XCTAssertFalse(app.staticTexts["export.share.status"].exists)
        assertLocalReceipt("verified 1 1", in: app)
    }

    func sharePersonalSelection() {
        let app = launchLocalExport("personal")
        pressExport("movies.watched", in: app)
        pressExport("ratings.mine", in: app)
        pressExport("names", in: app)
        pressExport("format.comma", in: app)
        pressExport("prepare", in: app)
        assertPreview(in: app, format: "CSV · Komma", scope: "Nur meine Bewertungen",
                      fields: "Namen der Bewertenden", backlog: 0, rated: 8, ratings: 9, rows: 11)
        submitLocalExport(in: app, includesBacklogRatings: false)
        assertDeliveryFinished(in: app)
    }

    func shareCancelAndFailureRequireExplicitRetry() {
        let app = launchLocalExport("retry")
        prepareFullExport(in: app)
        let size = assertFullPreview(in: app)
        submitLocalExport(in: app, includesBacklogRatings: true)
        waitLabel("export.share.status", equals: "Übergabe abgebrochen.", in: app)
        XCTAssertEqual(assertFullPreview(in: app), size)
        submitLocalExport(in: app, includesBacklogRatings: true, previousReceipt: "cancelled 1 1")
        waitLabel("export.share.status", equals: "Übergabe fehlgeschlagen.", in: app)
        XCTAssertEqual(assertFullPreview(in: app), size)
        submitLocalExport(in: app, includesBacklogRatings: true, previousReceipt: "failed 2 2")
        assertDeliveryFinished(in: app, attempts: 3)
    }

    private func prepareFullExport(in app: XCUIApplication, separator: String? = nil) {
        pressExport("full", in: app)
        XCTAssertFalse(app.buttons["export.prepare"].isEnabled)
        pressExport("backlog.include", in: app)
        pressExport("locations", in: app)
        if let separator { pressExport("format.\(separator)", in: app) }
        assertExtras(names: true, comments: true, locations: true, in: app)
        pressExport("prepare", in: app)
    }

    @discardableResult
    private func assertFullPreview(in app: XCUIApplication, csv: String? = nil) -> Int {
        assertPreview(in: app, format: csv ?? "JSON", scope: "Alle Clubbewertungen",
                      fields: "Namen der Bewertenden, Vollständige Kommentare, Sichtungsorte",
                      rated: 10, ratings: 20, rows: csv == nil ? nil : 22, markers: csv == nil ? 0 : 1)
    }
}
#endif
