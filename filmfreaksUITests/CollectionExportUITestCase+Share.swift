#if targetEnvironment(simulator)
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func launchLocalExport(_ scenario: String, largestText: Bool = false, search: Bool = false) -> XCUIApplication {
        var arguments = ["-shell-ui-export-share", scenario]
        if largestText {
            arguments += ["-shell-ui-export-large-text", "-UIPreferredContentSizeCategoryName",
                          "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        let app = launchExport(arguments: arguments, search: search)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        assertLocalReceipt("idle 0 0", in: app)
        XCTAssertFalse(app.buttons["export.share"].exists)
        XCTAssertFalse(app.buttons["export.save"].exists)
        XCTAssertFalse(app.staticTexts["export.share.status"].exists)
        return app
    }

    /// State, number of presentations and number of successful byte comparisons.
    func assertLocalReceipt(_ value: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.export.receipt", equals: value, in: app)
        XCTAssertEqual(app.staticTexts.matching(identifier: "shell.fixture.export.receipt").count, 1)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }

    func submitLocalExport(in app: XCUIApplication, includesBacklogRatings: Bool,
                           previousReceipt: String = "idle 0 0", directSave: Bool = false) {
        let decision = includesBacklogRatings
            ? "Verborgene Backlog-Bewertungen sind eingeschlossen."
            : "Keine Backlog-Bewertungen enthalten."
        waitLabel("export.share.backlog", equals: decision, in: app)
        waitLabel("export.share.notice",
                  equals: "Bereits übergebene Kopien können außerhalb der App bleiben. Du kannst sie hier nicht zurückholen.",
                  in: app)
        for (id, label) in [("export.save", "In Dateien sichern"), ("export.share", "Teilen")] {
            let actions = app.buttons.matching(identifier: id)
            XCTAssertEqual(actions.count, 1, id)
            XCTAssertEqual(actions.firstMatch.label, label, id)
        }
        // Preparing, reviewing and returning from a cancelled attempt cannot present anything by themselves.
        assertLocalReceipt(previousReceipt, in: app)
        pressExport(directSave ? "save" : "share", in: app)
    }

    func assertDeliveryFinished(in app: XCUIApplication, attempts: Int = 1, group: String = "Shell-Gruppe A") {
        waitLabel("export.share.status", equals: "Übergabe abgeschlossen.", in: app)
        XCTAssertTrue(app.staticTexts["export.preview.filename"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["export.share"].exists)
        assertExportDestination(in: app)
        assertSafeExport(in: app, group: group)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        assertLocalReceipt("verified \(attempts) \(attempts)", in: app)
    }
}
#endif
