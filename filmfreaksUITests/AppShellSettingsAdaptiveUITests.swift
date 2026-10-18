import XCTest
import UIKit

/// Local acceptance targets include narrow and wide iPad windows, not device heuristics.
final class AppShellSettingsAdaptiveUITests: AppShellSettingsUITestCase {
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
