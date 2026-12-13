import CoreGraphics
import XCTest

final class AcceptanceStatsMonthUITests: AppShellUITestCase {
    @MainActor
    func testMonthEdgesOpenOnlyFilmsOfTheSelectedYearAndKeepTheActivation() {
        let app = launchShell(arguments: ["-shell-ui-stats-progress", "-shell-ui-month-actions"])
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        let activation = app.staticTexts["shell.fixture.activationID"].label
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let scroll = statsScroll(in: app)
        let section = app.buttons["stats.section.filmYear"]
        revealForMeasurement(section, scroll: scroll, below: header, in: app)
        if section.value as? String != "Geöffnet" { section.tap() }
        XCTAssertEqual(section.value as? String, "Geöffnet")

        let cases: [(title: String, count: String, included: [Int], edge: CGFloat)] = [
            ("Oktober 2026", "2 Filme", [1, 2], 0.05),
            ("Oktober 2025", "1 Film", [3], 0.95)
        ]
        var identifiers = Set<String>()
        for item in cases {
            let label = "\(item.title), \(item.count)"
            let matches = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@",
                "stats.month.", label))
            let month = matches.firstMatch
            revealForMeasurement(month, scroll: scroll, below: header, in: app)
            XCTAssertEqual(matches.count, 1)
            let inserted = identifiers.insert(month.identifier)
            XCTAssertTrue(inserted.inserted)
            XCTAssertTrue(month.isEnabled)
            XCTAssertGreaterThanOrEqual(month.frame.width, 44)
            XCTAssertGreaterThanOrEqual(month.frame.height, 44)
            month.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: item.edge)).tap()
            let sheet = app.navigationBars[item.title]
            XCTAssertTrue(sheet.waitForExistence(timeout: 8))
            for index in [1, 2, 3, 4] {
                let row = app.staticTexts["Lokaler Statistikfilm \(index)"]
                if item.included.contains(index) {
                    XCTAssertTrue(row.waitForExistence(timeout: 5))
                } else {
                    XCTAssertFalse(row.exists)
                }
            }
            sheet.buttons["Fertig"].tap()
            XCTAssertTrue(sheet.waitForNonExistence(timeout: 8))
            waitLabel("shell.fixture.activationID", equals: activation, in: app)
            waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
            XCTAssertEqual(section.value as? String, "Geöffnet")
        }
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
    }

    @MainActor
    private func statsScroll(in app: XCUIApplication) -> XCUIElement {
        for id in ["stats.scroll", "shell.tab.stats"] where app.scrollViews[id].exists {
            return app.scrollViews[id]
        }
        // The native shell wrapper can own the identifier instead of the scroll view.
        return app.scrollViews.allElementsBoundByIndex.filter(\.isHittable)
            .max { $0.frame.height < $1.frame.height } ?? app
    }
}
