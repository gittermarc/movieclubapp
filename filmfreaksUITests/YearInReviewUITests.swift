#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

final class YearInReviewUITests: AppShellUITestCase {
    @MainActor
    func testClubHighlightsWhilePeopleArePending() {
        let app = launchStatistics(holdPeople: true)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        waitLabel("shell.fixture.stats.selectedPeople", equals: "1", in: app)
        openReview(in: app)
        for (id, value) in [
            ("cutoff", "Bis 30. September 2026"), ("films", "5 Filme"),
            ("undated", "1 Film ohne Sichtungsdatum"), ("busiest", "März · 3 Filme"),
            ("average", "8,625 von 10"), ("basis", "8 Zahlen aus 10 Beiträgen"),
            ("best.0", "Flut"), ("best.value.0", "9 von 10 · 3 Fazitstimmen"),
            ("spread.0", "Hafen"), ("spread.value.0", "Streuung 1,633 · 3 Einzelnoten"),
            ("genre.0", "Thriller · 3 Filme"), ("coverage", "Filme mit bekanntem Genre · 4 von 5"),
            ("contributors", "A · 4 Beiträge")
        ] {
            checkVisible(id, value, in: app)
            if id == "busiest" {
                checkMonth(3, contains: ["März", "3 Filme", "8,5 von 10"], in: app)
                checkMonth(9, contains: ["September", "läuft", "0 Filme"], in: app)
                checkMonth(10, contains: ["Oktober", "Steht noch aus"], in: app)
            }
        }
        // Opening and scrolling through the report must not start another person load.
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        app.buttons["shell.fixture.stats.release"].tap()
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    func testYearSelectionSurvivesTabsAndResizing() {
        let app = launchStatistics()
        openReview(in: app)
        selectYear("2025", in: app)
        checkVisible("cutoff", "Ganzes Jahr 2025", in: app)
        checkVisible("films", "4 Filme", in: app)
        checkVisible("average", "6,714 von 10", in: app)
        checkVisible("basis", "7 Zahlen aus 7 Beiträgen", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        checkVisible("cutoff", "Ganzes Jahr 2025", in: app, forward: false)
        for (action, width) in [("narrow", "320"), ("wide", "window")] {
            fixtureAction("year.\(action)", in: app)
            waitLabel("shell.fixture.width", equals: width, in: app)
            checkVisible("films", "4 Filme", in: app)
            assertYear("2025", in: app)
        }
        fixtureAction("year.dates", in: app)
        checkVisible("yearChanged", "Für 2025 gibt es keine Filme mehr. Ihr seht wieder 2026.", in: app)
        assertYear("2026", in: app)
        checkVisible("films", "5 Filme", in: app)
        checkVisible("undated", "5 Filme ohne Sichtungsdatum", in: app)
    }

    @MainActor
    func testChangesAndRecoveryUpdateTheVisibleYear() {
        let app = launchStatistics()
        openReview(in: app)
        checkVisible("basis", "8 Zahlen aus 10 Beiträgen", in: app)
        fixtureAction("year.save", in: app)
        checkVisible("basis", "9 Zahlen aus 11 Beiträgen", in: app)
        checkVisible("average", "8 von 10", in: app)
        fixtureAction("year.delete", in: app)
        checkVisible("basis", "8 Zahlen aus 10 Beiträgen", in: app)
        checkVisible("average", "8,625 von 10", in: app)
        fixtureAction("year.break", in: app)
        waitLabel("yearInReview.unavailable", equals: "Daten nicht verfügbar", in: app)
        XCTAssertFalse(yearControl(in: app).exists)
        XCTAssertFalse(app.staticTexts["yearInReview.films"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.empty"].exists)
        fixtureAction("year.restore", in: app)
        checkVisible("films", "5 Filme", in: app)
        checkVisible("basis", "8 Zahlen aus 10 Beiträgen", in: app)
        fixtureAction("year.removeC", in: app)
        checkVisible("basis", "6 Zahlen aus 7 Beiträgen", in: app)
        checkVisible("average", "8,333 von 10", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.statsPathCount"].label, "1")
    }

    @MainActor
    func testReturnKeepsStatsFiltersAndDisclosure() {
        let app = launchStatistics()
        let range = app.buttons["stats.range.last30"]
        let members = app.buttons["stats.section.members"]
        let scroll = statsScroll(in: app)
        // The PR01 films have no stored location. Select the corresponding
        // real filter while the full history still offers it.
        let location = app.descendants(matching: .any).matching(identifier: "stats.filter.location").firstMatch
        revealInViewport(location, name: "Ort", scroll: scroll, in: app, attempts: 12).tap()
        let missingLocation = app.buttons["Ohne Angabe"].firstMatch
        XCTAssertTrue(missingLocation.waitForExistence(timeout: 5))
        missingLocation.tap()
        let selected = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@",
                                   "Ohne Angabe", "Ohne Angabe"), object: location)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 8), .completed)
        revealInViewport(range, name: "Zeitraum", scroll: scroll, in: app, attempts: 12).tap()
        XCTAssertEqual(range.value as? String, "Ausgewählt")
        revealInViewport(members, name: "Mitglieder", scroll: scroll, in: app, attempts: 24).tap()
        XCTAssertEqual(members.value as? String, "Geöffnet")
        openReview(in: app)
        checkVisible("films", "5 Filme", in: app)
        let bar = app.navigationBars["Unser Jahr"]
        let back = bar.buttons.matching(NSPredicate(
            format: "label == %@ OR label == %@ OR label == %@ OR identifier == %@",
            "Statistiken", "Zurück", "Back", "BackButton")).firstMatch
        if back.exists { back.tap() }
        else { bar.buttons.element(boundBy: 0).tap() }
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
        let entry = app.buttons["shell.stats.yearInReview"]
        let stayed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: entry)
        XCTAssertEqual(XCTWaiter.wait(for: [stayed], timeout: 8), .completed)
        revealInViewport(members, name: "Offener Bereich", scroll: scroll, in: app, attempts: 24,
                         initiallyForward: false)
        XCTAssertEqual(members.value as? String, "Geöffnet")
        revealInViewport(location, name: "Aktiver Ort", scroll: scroll, in: app, attempts: 24,
                         initiallyForward: false)
        XCTAssertTrue(location.label.contains("Ohne Angabe")
            || (location.value as? String)?.contains("Ohne Angabe") == true)
        revealInViewport(range, name: "Aktiver Zeitraum", scroll: scroll, in: app, attempts: 24,
                         initiallyForward: false)
        XCTAssertEqual(range.value as? String, "Ausgewählt")
    }
}

/// Shared navigation and measurement steps for the isolated review suites.
protocol YearInReviewUIFlow {}

extension YearInReviewUITests: YearInReviewUIFlow {}

extension YearInReviewUIFlow where Self: AppShellUITestCase {
    @MainActor
    func launchStatistics(holdPeople: Bool = false) -> XCUIApplication {
        let extra = holdPeople ? ["-shell-ui-year-in-review-hold-people"] : []
        let app = launchShell(arguments: ["-shell-ui-year-in-review"] + extra)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        let status = app.staticTexts["stats.snapshot.state"]
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "available"),
                                              object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 8), .completed)
        return app
    }

    @MainActor
    func statsScroll(in app: XCUIApplication) -> XCUIElement {
        let direct = app.scrollViews["stats.scroll"]
        if direct.exists { return direct }
        let wrapped = app.scrollViews["shell.tab.stats"]
        if wrapped.exists { return wrapped }
        return app.scrollViews.allElementsBoundByIndex.filter(\.isHittable)
            .max { $0.frame.height < $1.frame.height } ?? app
    }

    @MainActor
    func openReview(in app: XCUIApplication) {
        let entry = app.buttons["shell.stats.yearInReview"]
        revealInViewport(entry, name: "Jahresrückblick", scroll: statsScroll(in: app),
                         in: app, attempts: 32)
        XCTAssertTrue(entry.label.contains("Jahresrückblick"))
        XCTAssertGreaterThanOrEqual(entry.frame.height, 44)
        entry.tap()
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        XCTAssertTrue(app.navigationBars["Unser Jahr"].waitForExistence(timeout: 8))
        assertYear("2026", in: app)
    }

    @MainActor
    func yearControl(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "yearInReview.year").firstMatch
    }

    @MainActor
    func assertYear(_ year: String, in app: XCUIApplication) {
        let button = yearControl(in: app)
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", year), object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 8), .completed)
    }

    @MainActor
    func selectYear(_ year: String, in app: XCUIApplication) {
        let button = yearControl(in: app)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
        let option = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@",
                                                     "yearInReview.year.\(year)", year)).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        assertYear(year, in: app)
    }

    @MainActor
    func checkMonth(_ month: Int, contains values: [String], in app: XCUIApplication) {
        let id = "yearInReview.month.\(month)"
        let monthRow = app.descendants(matching: .any).matching(identifier: id).firstMatch
        revealInViewport(monthRow, name: id, scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24)
        for value in values { XCTAssertTrue(monthRow.label.contains(value), monthRow.label) }
    }

    @MainActor
    func checkVisible(_ id: String, _ expected: String, in app: XCUIApplication, forward: Bool = true) {
        let identifier = "yearInReview.\(id)"
        let scroll = app.scrollViews["yearInReview.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        let row = app.staticTexts[identifier]
        revealReviewValue(row, identifier: identifier, scroll: scroll, in: app, forward: forward)
        waitLabel(identifier, equals: expected, in: app)
        if !row.isHittable {
            // A loading phase can return the scroll view to its top while the label changes.
            revealReviewValue(row, identifier: identifier, scroll: scroll, in: app, forward: true)
        }
        XCTAssertTrue(row.isHittable)
    }

    @MainActor
    private func revealReviewValue(_ row: XCUIElement, identifier: String, scroll: XCUIElement,
                                   in app: XCUIApplication, forward: Bool) {
        // After closing the editor at large type the film count can be below the tabs.
        // Move along the same free margin used to reach the card entry on this page.
        if identifier == "yearInReview.films", row.exists {
            let window = app.windows.firstMatch.frame
            let tabs = app.tabBars.firstMatch
            let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
            if header.exists, let area = ShellViewportGesture.visibleArea(
                window: window, scroll: scroll.frame, pinnedBottom: header.frame.maxY,
                tabBar: tabs.exists ? tabs.frame : nil
            ), row.frame.midY >= area.maxY {
                viewportLog(identifier, scroll: scroll, inset: nil, in: app)
                revealForMeasurement(row, scroll: scroll, below: header, in: app,
                                     attempts: 24, centerWrappedStats: true)
                return
            }
        }
        revealInViewport(row, name: identifier, scroll: scroll, in: app,
                         attempts: 24, initiallyForward: forward)
    }
}
#endif
