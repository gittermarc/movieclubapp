import XCTest
import UIKit

final class AppShellContextVisibilityUITests: AppShellLayoutUITestCase {
    @MainActor
    func testAllFivePortraitTabsKeepContextAndTheirFirstControlsSeparatedAndOperable() {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchShell()
        for (title, tab) in [("Club", "club"), ("Filme", "movies"), ("Entdecken", "discover"),
                             ("Statistik", "stats"), ("Einstellungen", "settings")] {
            selectTab(title, rawValue: tab, in: app)
            assertContext(in: app)
            switch tab {
            case "movies":
                assertBelowContext(element("content.list.mode", in: app), in: app)
                let filter = app.buttons["content.controls.filterSort"]
                assertBelowContext(filter, in: app)
                filter.tap()
                XCTAssertTrue(app.buttons["content.filter.person"].waitForExistence(timeout: 5))
                let sort = app.buttons["content.sort.dateNewest"]
                XCTAssertTrue(sort.waitForExistence(timeout: 5))
                sort.tap()
            case "discover":
                assertBelowContext(app.textFields["discover.search.field"], in: app)
                assertBelowContext(app.buttons["discover.search.scan"], in: app)
            case "stats":
                assertBelowContext(app.buttons["stats.range.last30"], in: app)
                for identifier in ["shell.stats.timeline", "shell.stats.goals"] {
                    let button = app.buttons[identifier]
                    revealStatsSecondary(button, in: app)
                    assertBelowContext(button, in: app)
                }
            case "settings":
                assertBelowContext(app.buttons["settings.display"], in: app)
                let search = app.searchFields.firstMatch
                XCTAssertTrue(search.exists && search.isHittable)
                XCTAssertFalse(search.frame.intersects(element("shell.header", in: app).frame))
            default: break
            }
            app.buttons["content.context.group"].tap()
            let groups = app.navigationBars["Gruppen"]
            XCTAssertTrue(groups.waitForExistence(timeout: 5))
            groups.buttons["Fertig"].tap()
            XCTAssertTrue(groups.waitForNonExistence(timeout: 5))
            waitLabel("shell.fixture.selectedTab", equals: tab, in: app)
        }
    }

    @MainActor
    func testLongNamesAtAccessibilitySizeKeepFullLabelsAndUncoveredControls() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchShell(arguments: ["-shell-ui-long-layout-context", "-UIPreferredContentSizeCategoryName",
                                          "UICTContentSizeCategoryAccessibilityXXXL"])
        let store = app.staticTexts["shell.fixture.storeIdentity"].label
        for (title, tab) in [("Club", "club"), ("Filme", "movies"), ("Entdecken", "discover"),
                             ("Statistik", "stats"), ("Einstellungen", "settings")] {
            selectTab(title, rawValue: tab, in: app)
            assertContext(in: app)
            XCTAssertTrue(app.buttons["content.context.group"].label.contains("besonders langen Gruppennamen"))
            XCTAssertTrue(app.buttons["content.context.member"].label.contains("besonders langen Anzeigenamen"))
            if tab == "movies" {
                assertBelowContext(app.buttons["content.controls.filterSort"], in: app)
            } else if tab == "discover" {
                assertBelowContext(app.textFields["discover.search.field"], in: app)
            }
        }
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, store)
    }

    @MainActor
    func testIPadSplitChangesHeaderOwnerWithoutLosingMovieOrCreatingAnotherDetail() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchShell()
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900, "Benötigt ein breites iPad-Fenster.")
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        assertContext(in: app)
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        let id = app.staticTexts["shell.fixture.selectedMovieID"].label
        for size in ["compact", "wide", "compact"] {
            fixtureAction("resize.\(size)", in: app)
            waitLabel("shell.movies.layout", equals: size == "wide" ? "twoColumns" : "compact", in: app)
            assertContext(in: app)
            waitLabel("shell.fixture.selectedMovieID", equals: id, in: app)
            waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
        }
        app.buttons["shell.movies.back"].tap()
        waitLabel("shell.fixture.moviePathCount", equals: "0", in: app)
        assertBelowContext(app.buttons["content.controls.filterSort"], in: app)
    }

    @MainActor
    private func revealStatsSecondary(_ element: XCUIElement, in app: XCUIApplication) {
        let direct = app.scrollViews["stats.scroll"]
        let shell = app.scrollViews["shell.tab.stats"]
        let scroll = direct.exists ? direct : (shell.exists ? shell : app.scrollViews.allElementsBoundByIndex
            .filter(\.isHittable).max { $0.frame.height < $1.frame.height } ?? app)
        for _ in 0..<20 {
            let bottom = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : app.windows.firstMatch.frame.maxY
            if element.isHittable && element.frame.maxY <= bottom + 1 { return }
            scroll.swipeUp()
        }
        XCTFail("Sekundärer Statistikzugang nicht sichtbar: \(element.identifier)")
    }

}
