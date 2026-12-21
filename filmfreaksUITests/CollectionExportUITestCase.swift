#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

/// Both suites enter the real Settings stack of an isolated shell.
class CollectionExportUITestCase: AppShellSettingsUITestCase {
    @MainActor
    func verifyWindow(in app: XCUIApplication) {
        let frame = app.windows.firstMatch.frame
        XCTAssertLessThan(frame.width, frame.height)
        XCTAssertLessThan(frame.width, 540)
    }

    @MainActor
    func launchExport(arguments: [String] = [], search: Bool = false) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-export"] + arguments)
        verifyWindow(in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        openDirectSettings(in: app)
        if search {
            let field = app.searchFields["Einstellungen durchsuchen"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText("JSON\n")
            XCTAssertTrue(app.buttons["settings.display"].waitForNonExistence(timeout: 5))
            XCTAssertFalse(app.buttons["settings.recovery"].exists)
        }
        openExportRow(in: app)
        return app
    }
}

@MainActor
extension CollectionExportUITestCase {
    func openExportRow(in app: XCUIApplication) {
        waitLabel("shell.fixture.settingsPathCount", equals: "0", in: app)
        let links = app.buttons.matching(identifier: "settings.export")
        let row = revealInViewport(links.firstMatch, name: "settings.export", scroll: app.windows.firstMatch,
                                   in: app, attempts: 24, successor: app.buttons["settings.sync.details"])
        XCTAssertEqual(links.count, 1)
        XCTAssertTrue(row.label.contains("Sammlung exportieren"))
        XCTAssertTrue(row.isEnabled)
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        assertExportDestination(in: app)
    }

    func assertExportDestination(in app: XCUIApplication) {
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
        XCTAssertTrue(app.navigationBars["Sammlung exportieren"].waitForExistence(timeout: 5))
        let scrolls = app.scrollViews.matching(identifier: "export.scroll")
        XCTAssertTrue(scrolls.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(scrolls.count, 1)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }

    func backToSettings(in app: XCUIApplication) {
        let bar = app.navigationBars["Sammlung exportieren"]
        let back = bar.buttons.matching(NSPredicate(
            format: "identifier IN %@ OR label IN %@", ["BackButton", "Back"], ["Einstellungen", "Zurück", "Back"]
        )).firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 5))
        back.tap()
        assertSingleSettings(in: app)
        XCTAssertTrue(app.scrollViews["export.scroll"].waitForNonExistence(timeout: 5))
    }

    func reachExport(_ element: XCUIElement, id: String, in app: XCUIApplication) {
        let scroll = app.scrollViews["export.scroll"]
        revealInViewport(element, name: id, scroll: scroll, in: app, attempts: 48)
        XCTAssertGreaterThanOrEqual(element.frame.minX, scroll.frame.minX - 1)
        XCTAssertLessThanOrEqual(element.frame.maxX, scroll.frame.maxX + 1)
    }

    func pressExport(_ id: String, in app: XCUIApplication) {
        let button = app.buttons["export.\(id)"]
        reachExport(button, id: id, in: app)
        XCTAssertTrue(button.isEnabled)
        let frame = button.frame
        // Subtracting fractional screen coordinates can put a 44 pt height
        // just below 44. Allow one floating-point step at the larger edge scale.
        let rounding = max(frame.minY.ulp, frame.maxY.ulp)
        XCTAssertGreaterThanOrEqual(frame.height, 44 - rounding, "export.\(id) · \(frame)")
        // A multiline action can be taller than the viewport. Tap the exposed
        // center verified by revealInViewport, with no second automatic scroll.
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
}
#endif
