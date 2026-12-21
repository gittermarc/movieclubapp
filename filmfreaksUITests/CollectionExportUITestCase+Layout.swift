#if targetEnvironment(simulator)
import UIKit
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func maximumTextAndWindowChanges(pad: Bool) {
        let app = launchExport(arguments: ["-shell-ui-export-large-text", "-UIPreferredContentSizeCategoryName",
                                           "UICTContentSizeCategoryAccessibilityXXXL"])
        let scroll = app.scrollViews["export.scroll"]
        if pad {
            fixtureAction("resize.compact", in: app)
            waitLabel("shell.fixture.width", equals: "540", in: app)
        }
        assertExportDestination(in: app)
        let narrow = scroll.frame.width
        XCTAssertGreaterThan(narrow, 0)
        XCTAssertLessThanOrEqual(narrow, 541)
        let group = app.staticTexts["export.group"]
        reachExport(group, id: "group", in: app)
        XCTAssertGreaterThan(group.frame.height, 40)
        pressExport("full", in: app)
        pressExport("backlog.include", in: app)
        pressExport("prepare", in: app)
        let narrowSize = assertLargePreview(in: app)
        reachExport(app.buttons["export.edit"], id: "edit", in: app)

        if pad {
            fixtureAction("resize.wide", in: app)
            waitLabel("shell.fixture.width", equals: "window", in: app)
            verifyWindow(in: app)
        } else {
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height)
        }
        assertExportDestination(in: app)
        XCTAssertGreaterThan(scroll.frame.width, narrow)
        XCTAssertEqual(assertLargePreview(in: app), narrowSize)
        pressExport("edit", in: app)
        assertChoice("ratings.all", in: app)
        assertNoPreview(in: app)
    }

    private func assertLargePreview(in app: XCUIApplication) -> Int {
        let size = assertPreview(in: app, scope: "Alle Clubbewertungen",
                                 fields: "Namen der Bewertenden, Vollständige Kommentare",
                                 rated: 10, ratings: 20)
        reachExport(app.staticTexts["export.preview.ratings"], id: "ratings", in: app)
        return size
    }
}
#endif
