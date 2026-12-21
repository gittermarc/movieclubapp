#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func assertSafeExport(in app: XCUIApplication, profile: Bool = true, group: String = "Shell-Gruppe A") {
        waitLabel("export.group", equals: group, in: app)
        assertChoice("movies.both", in: app)
        assertChoice("ratings.none", in: app)
        assertChoice("format.json", in: app)
        for id in ["movies.watched", "movies.backlog", "ratings.mine", "ratings.all",
                   "format.semicolon", "format.comma"] {
            assertChoice(id, selected: false, in: app)
        }
        XCTAssertEqual(app.buttons["export.ratings.mine"].isEnabled, profile)
        XCTAssertTrue(app.buttons["export.ratings.all"].isEnabled)
        XCTAssertFalse(app.buttons["export.backlog.include"].exists)
        XCTAssertFalse(app.buttons["export.backlog.exclude"].exists)
        assertExtras(names: false, comments: false, locations: false, in: app)
        XCTAssertFalse(app.buttons["export.names"].isEnabled)
        XCTAssertFalse(app.buttons["export.comments"].isEnabled)
        XCTAssertTrue(app.buttons["export.locations"].isEnabled)
        XCTAssertTrue(app.buttons["export.prepare"].isEnabled)
        XCTAssertFalse(app.staticTexts["export.status"].exists)
        assertNoPreview(in: app)
    }

    func assertChoice(_ id: String, selected: Bool = true, in app: XCUIApplication) {
        let button = app.buttons["export.\(id)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), id)
        XCTAssertTrue(button.wait(for: \.isSelected, toEqual: selected, timeout: 5), id)
        XCTAssertEqual(button.value as? String, selected ? "Ausgewählt" : "Nicht ausgewählt", id)
    }

    func assertExtras(names: Bool, comments: Bool, locations: Bool, in app: XCUIApplication) {
        for (id, on) in [("names", names), ("comments", comments), ("locations", locations)] {
            XCTAssertEqual(app.buttons["export.\(id)"].value as? String, on ? "Ein" : "Aus", id)
        }
    }

    func assertNoPreview(in app: XCUIApplication) {
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@",
                                                           "export.preview.")).firstMatch.exists)
        XCTAssertFalse(app.buttons["export.edit"].exists)
        XCTAssertFalse(app.buttons["export.save"].exists)
        XCTAssertFalse(app.buttons["export.share"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }

    /// Expectations are fixture facts, never labels from the fixture panel or state injected into the preview.
    @discardableResult
    func assertPreview(in app: XCUIApplication, format: String = "JSON", scope: String = "Nur Filme",
                       fields: String = "Keine", watched: Int = 10, backlog: Int = 2,
                       rated: Int = 0, ratings: Int = 0, rows: Int? = nil, markers: Int = 0) -> Int {
        let filename = app.staticTexts["export.preview.filename"]
        XCTAssertTrue(filename.waitForExistence(timeout: 10))
        XCTAssertEqual(filename.label, rows == nil ? "Sammlung.json" : "Sammlung.csv")
        let expected = [
            "version": "Schemaversion 1", "time": "Erstellt 30.09.2026 · 12:00:00.000 UTC",
            "format": format, "scope": scope, "fields": "Zusatzfelder \(fields)",
            "watched": "Gesehen \(watched)", "backlog": "Backlog \(backlog)", "films": "Filme \(watched + backlog)",
            "rated": "Mit Beiträgen \(rated)", "unrated": "Ohne Beiträge \(watched + backlog - rated)",
            "ratings": "Beiträge \(ratings)"
        ]
        for (id, value) in expected {
            XCTAssertEqual(app.staticTexts["export.preview.\(id)"].label, value, id)
        }
        let dataRows = app.staticTexts["export.preview.rows"]
        let markedCells = app.staticTexts["export.preview.markers"]
        if let rows {
            XCTAssertEqual(dataRows.label, "Datenzeilen \(rows)")
            XCTAssertEqual(markedCells.label, "Markierte Textzellen \(markers)")
        } else {
            XCTAssertFalse(dataRows.exists)
            XCTAssertFalse(markedCells.exists)
        }
        let size = app.staticTexts["export.preview.bytes"].label
        let bytes = Int(size.prefix { $0.isNumber }) ?? 0
        XCTAssertGreaterThan(bytes, 0)
        XCTAssertEqual(size, "\(bytes) Byte")
        XCTAssertTrue(app.buttons["export.edit"].exists)
        XCTAssertFalse(app.buttons["export.prepare"].exists)
        let hasReceiver = app.staticTexts["shell.fixture.export.receipt"].exists
        XCTAssertEqual(app.buttons["export.share"].exists, hasReceiver)
        XCTAssertEqual(app.buttons["export.save"].exists, hasReceiver)
        if !hasReceiver {
            XCTAssertFalse(app.buttons["Teilen"].exists)
            XCTAssertFalse(app.buttons["In Dateien sichern"].exists)
        }
        XCTAssertFalse(app.buttons["Speichern"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        return bytes
    }
}
#endif
