import XCTest
import UIKit

/// Local acceptance targets include narrow and wide iPad windows, not device heuristics.
final class AppShellSettingsAdaptiveUITests: AppShellSettingsUITestCase {
    // Both direct transitions and the trips through Settings must use the
    // native navigation. A window-wide title match can find a different
    // button while the sidebar is collapsed.
    @MainActor
    override func selectTab(_ title: String, rawValue: String, in app: XCUIApplication) {
        let tab = app.tabBars.buttons[title]
        let target: XCUIElement
        let route: String
        if tab.exists && tab.isHittable {
            target = tab
            route = "Tableiste"
        } else {
            let row = app.cells.containing(.staticText, identifier: title).firstMatch
            if row.exists && row.isHittable {
                route = "sichtbare Seitenleiste"
            } else {
                let toggle = app.buttons.matching(NSPredicate(
                    format: "identifier ==[c] %@ OR label CONTAINS[c] %@ OR label CONTAINS[c] %@",
                    "ToggleSideBar", "Seitenleiste", "Sidebar"
                )).firstMatch
                guard toggle.exists && toggle.isHittable else {
                    XCTFail("Kein erreichbarer Seitenleistenschalter für \(rawValue).")
                    return
                }
                toggle.tap()
                route = "geöffnete Seitenleiste"
            }
            // Resolve the cell again after the sidebar transition.
            target = app.cells.containing(.staticText, identifier: title).firstMatch
        }
        print("TMC-PR02-FIX14 · Ziel \(rawValue) · \(route)")
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        XCTAssertTrue(target.isHittable)
        target.tap()
        waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
    }

    @MainActor
    func testSettingsStaysReachableWhileTheSelectedMovieChangesWindowWidth() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchShell()
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900,
                      "Dieser Test benötigt ein iPad-Fenster ab 900 Punkten in Querformat.")
        selectTab("Filme", rawValue: "movies", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        fixtureAction("movie", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        fixtureAction("resize.compact", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        fixtureAction("resize.wide", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "A29D3723-EF99-4F96-BD93-A221C603A400", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
    }

    @MainActor
    func testMaximumAccessibilityTextKeepsSettingsTabReachableInNarrowAndWideIPadWindows() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchShell(arguments: ["-UIPreferredContentSizeCategoryName",
                                          "UICTContentSizeCategoryAccessibilityXXXL"])
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900,
                      "Dieser Test benötigt ein iPad-Fenster ab 900 Punkten in Querformat.")
        for narrow in [false, true] {
            if narrow { fixtureAction("resize.compact", in: app) }
            waitLabel("shell.fixture.width", equals: narrow ? "540" : "window", in: app)
            for (title, rawValue) in [("Club", "club"), ("Filme", "movies"),
                                      ("Entdecken", "discover"), ("Statistik", "stats")] {
                selectTab(title, rawValue: rawValue, in: app)
                openDirectSettings(in: app)
                leaveSettings(in: app, returningTo: rawValue)
                waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
            }
        }
        fixtureAction("movie", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        openDirectSettings(in: app)
        leaveSettings(in: app, returningTo: "movies")
        waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
    }
}
