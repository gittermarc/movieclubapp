import CoreGraphics
import XCTest

/// Uses the existing isolated production shell, real navigation and local store fields.
final class AppShellSettingsRefinementUITests: AppShellSettingsUITestCase {
    @MainActor
    func testEverydaySettingsLeadAndDiagnosticsStayBehindTheirDetailLink() {
        let app = launchShell()
        openDirectSettings(in: app)
        let display = app.buttons["settings.display"]
        let region = app.buttons["settings.streaming.region"]
        let providers = app.buttons["settings.streaming.providers"]
        reveal(display, in: app)
        XCTAssertTrue(display.isHittable)
        reveal(region, in: app)
        XCTAssertTrue(region.isHittable)
        reveal(providers, in: app)
        XCTAssertTrue(providers.isHittable)
        XCTAssertFalse(app.staticTexts["settings.sync.groupID"].exists)
        XCTAssertFalse(app.buttons["settings.recovery"].exists)

        openSyncDetails(in: app)
        XCTAssertTrue(app.staticTexts["settings.sync.groupID"].waitForExistence(timeout: 5))
        let recovery = app.buttons["settings.recovery"]
        reveal(recovery, in: app)
        recovery.tap()
        XCTAssertTrue(app.navigationBars["Sammlung wiederherstellen"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.settingsPathCount", equals: "2", in: app)
        XCTAssertTrue(app.buttons["movie-cache-recovery-read"].exists)
    }

    @MainActor
    func testGroupSearchOpensTheSameDetailsAndTabChangesRetainThem() {
        let app = launchShell()
        openDirectSettings(in: app)
        let search = app.searchFields["Einstellungen durchsuchen"]
        search.tap()
        search.typeText("Gruppendiagnose\n")
        XCTAssertTrue(app.buttons["settings.discovery.details"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["settings.display"].exists)
        openSyncDetails(in: app, viaGroups: true)

        selectTab("Club", rawValue: "club", in: app)
        selectTab("Einstellungen", rawValue: "settings", in: app)
        XCTAssertTrue(app.navigationBars["iCloud & Gruppen"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)

        fixtureAction("group", in: app)
        waitLabel("shell.fixture.settingsPathCount", equals: "0", in: app)
        assertSingleSettings(in: app)
        XCTAssertEqual(search.value as? String, "Gruppendiagnose")
        XCTAssertTrue(app.buttons["settings.discovery.details"].exists)
    }

    @MainActor
    func testRecoverySearchKeepsTheExistingDirectDestination() {
        let app = launchShell()
        openDirectSettings(in: app)
        let search = app.searchFields["Einstellungen durchsuchen"]
        search.tap()
        search.typeText("Wiederherstellung\n")
        let recovery = app.buttons["settings.recovery"]
        reveal(recovery, in: app)
        XCTAssertFalse(app.buttons["settings.sync.details"].exists)
        recovery.tap()
        XCTAssertTrue(app.navigationBars["Sammlung wiederherstellen"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
    }

    @MainActor
    func testLongContextAndMaximumTextKeepCompleteDiagnosticsReachable() {
        let app = launchShell(arguments: ["-shell-ui-long-layout-context", "-shell-ui-settings-errors",
                                          "-UIPreferredContentSizeCategoryName",
                                          "UICTContentSizeCategoryAccessibilityXXXL"])
        openDirectSettings(in: app)
        openLargeTextSyncDetails(in: app)
        // The details List has no identifier of its own. Use the window
        // clipped to the navigation, context and tabs, then remeasure each row.
        let window = app.windows.firstMatch
        let group = app.staticTexts["settings.sync.group"]
        revealInViewport(group, name: "FIX15-Diagnose-Gruppe", scroll: window, in: app,
                         attempts: 12, successor: app.staticTexts["settings.sync.groupID"])
        XCTAssertTrue(group.exists)
        XCTAssertTrue(group.isHittable)
        XCTAssertTrue(group.label.contains("besonders langen Gruppennamen"))
        let error = app.staticTexts["settings.sync.error"]
        revealInViewport(error, name: "FIX15-Diagnose-Fehler", scroll: window, in: app,
                         attempts: 12, successor: app.buttons["settings.sync.retry"])
        XCTAssertTrue(error.exists)
        XCTAssertTrue(error.isHittable)
        XCTAssertTrue(error.label.contains("Letzte Zeile des Mitgliederfehlers."))
        XCTAssertGreaterThan(error.frame.height, 70)
    }

    @MainActor
    private func openLargeTextSyncDetails(in app: XCUIApplication) {
        // The large summary can be taller than the strip between header and
        // tabs. Tap the very center that revealInViewport verified, once.
        let links = app.buttons.matching(identifier: "settings.sync.details")
        let link = revealInViewport(links.firstMatch, name: "PR11-FIX02-Diagnose-Link",
                                    scroll: app.windows.firstMatch, in: app, attempts: 12,
                                    successor: app.buttons["settings.discovery.details"])
        XCTAssertEqual(links.count, 1)
        XCTAssertTrue(link.exists)
        XCTAssertTrue(link.isEnabled)
        XCTAssertTrue(link.isHittable)
        link.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let opened = app.navigationBars["iCloud & Gruppen"].waitForExistence(timeout: 5)
        if !opened { viewportEvidence("PR11-FIX02-Diagnose-Ziel", in: app) }
        XCTAssertTrue(opened)
        waitLabel("shell.fixture.settingsPathCount", equals: "1", in: app)
    }
}
