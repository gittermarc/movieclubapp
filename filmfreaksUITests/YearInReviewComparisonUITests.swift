#if targetEnvironment(simulator)
import Foundation
import UIKit
import XCTest

final class YearInReviewComparisonUITests: AppShellUITestCase {
    @MainActor
    func testFairClubAndPersonalComparisonsKeepTheirSampleSizes() {
        let app = launchStatistics()
        openReview(in: app)
        XCTAssertEqual(yearControl(in: app).label, "Jahr wählen. Unser Jahr, 1. Januar bis 30. September")
        comparison([
            ("selected.range", "1. Januar bis 30. September 2026"),
            ("selected.films", "5 Filme"), ("selected.average", "8,625 von 10"),
            ("selected.basis", "8 Noten zu 3 Filmen"),
            ("previous.range", "1. Januar bis 30. September 2025"),
            ("previous.films", "3 Filme"), ("previous.average", "7 von 10"),
            ("previous.basis", "6 Noten zu 3 Filmen"),
            ("films", "2 Filme mehr"), ("average", "Der Schnitt liegt um 1,625 Punkte höher.")
        ], in: app)
        showPersonal(in: app)
        XCTAssertEqual(yearControl(in: app).label, "Jahr wählen. Mein Jahr, 1. Januar bis 30. September")
        comparison([
            ("selected.films", "4 Filme mit deinem Beitrag"), ("selected.average", "7,667 von 10"),
            ("selected.basis", "3 Noten zu 3 Filmen"),
            ("previous.films", "3 Filme mit deinem Beitrag"), ("previous.average", "7 von 10"),
            ("previous.basis", "3 Noten zu 3 Filmen"),
            ("films", "1 Film mehr mit deinem Beitrag"),
            ("average", "Du hast im Schnitt 0,667 Punkte höher bewertet.")
        ], in: app)

        chooseEarlierYear(in: app)
        XCTAssertEqual(yearControl(in: app).label, "Jahr wählen. Mein Jahr, 1. Januar bis 31. Dezember")
        checkVisible("personal.average", "6,5 von 10", in: app)
        comparison([
            ("selected.range", "1. Januar bis 31. Dezember 2025"),
            ("selected.films", "4 Filme mit deinem Beitrag"),
            ("previous.range", "1. Januar bis 31. Dezember 2024"),
            ("previous.average", "Keine Note"),
            ("films", "Für 2024 fehlt die Vergleichsbasis."),
            ("average", "Für den Vergleich der Durchschnittsnoten brauchen beide Zeiträume mindestens 3 Filme mit Note.")
        ], in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.comparison.previous.basis"].exists)
    }

    @MainActor
    func testGenreShiftKeepsBothFractions() {
        let app = launchStatistics()
        openReview(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkVisible("comparison.noGenreBasis",
                     "Für einen Vergleich brauchen beide Zeiträume mindestens 3 Filme mit bekanntem Genre. 2026 · 4 Filme / 2025 · 0 Filme",
                     in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.comparison.genre.0"].exists)
        fixtureAction("year.genres", in: app)
        XCTAssertTrue(app.staticTexts["yearInReview.comparison.noGenreBasis"].waitForNonExistence(timeout: 8))
        let genres = [("genre.0", "Thriller · 50 Prozentpunkte mehr"),
                      ("genre.basis.0", "2026 · 3 von 4 Filmen / 2025 · 1 von 4 Filmen")]
        comparison(genres, in: app)
        showPersonal(in: app)
        comparison(genres, in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.comparison.genre.1"].exists)
        tapPerspective("club", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
    }

    @MainActor
    func testClubReopensCurrentYearAfterRotationAndOrdinaryTabChanges() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchStatistics()
        openReview(in: app)
        let original = try openingID(in: app)
        chooseEarlierYear(in: app)
        showPersonal(in: app)
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let window = app.windows.firstMatch
            let expected = orientation.isLandscape ? "landscape" : "portrait"
            XCTAssertTrue(window.wait(for: \.reviewWindowAspect, toEqual: expected, timeout: 8))
            waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
            XCTAssertTrue(app.navigationBars["Mein Jahr"].waitForExistence(timeout: 8))
            let frame = window.frame
            if orientation == .portrait { XCTAssertGreaterThan(frame.height, frame.width) }
            else { XCTAssertGreaterThan(frame.width, frame.height) }
            assertYear("2025", in: app)
            checkVisible("personal.average", "6,5 von 10", in: app)
            XCTAssertEqual(try openingID(in: app), original)
        }
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        XCTAssertTrue(app.navigationBars["Mein Jahr"].waitForExistence(timeout: 8))
        assertYear("2025", in: app)
        XCTAssertEqual(try openingID(in: app), original)

        selectTab("Club", rawValue: "club", in: app)
        enterFromClub(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        XCTAssertNotEqual(try openingID(in: app), original)
        checkProfile("A", selected: "A", in: app)
        checkVisible("comparison.films", "2 Filme mehr", in: app)
    }

    @MainActor
    func testClubWithoutProfileRecoversAndOpensPastYears() {
        let app = launchShell(arguments: ["-shell-ui-year-in-review"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        let entry = app.buttons["shell.club.yearInReview"]
        let scroll = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        revealInViewport(entry, name: "Rückblick im Club", scroll: scroll, in: app, attempts: 40)
        fixtureAction("year.break", in: app)
        let explanation = app.staticTexts["shell.club.yearInReview.unavailable"]
        XCTAssertTrue(entry.wait(for: \.isEnabled, toEqual: false, timeout: 8))
        revealInViewport(explanation, name: "Lesefehler", scroll: scroll, in: app, attempts: 40)
        XCTAssertTrue(explanation.label.contains("Filme und Mitglieder"))
        XCTAssertTrue(entry.exists)
        XCTAssertFalse(entry.isEnabled)
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        fixtureAction("year.restore", in: app)
        XCTAssertTrue(explanation.waitForNonExistence(timeout: 8))
        XCTAssertTrue(entry.wait(for: \.isEnabled, toEqual: true, timeout: 8))
        fixtureAction("year.deselect", in: app)
        waitLabel("shell.fixture.year.selected", equals: "Abgewählt", in: app)
        fixtureAction("year.pastOnly", in: app)
        revealInViewport(app.staticTexts["shell.club.year-count"], name: "Leeres Filmjahr",
                         scroll: scroll, in: app, attempts: 40)
        waitLabel("shell.club.year-count", equals: "0 Filme im Jahr 2026", in: app)
        enterFromClub(in: app)
        checkClub(year: "2026", films: "0 Filme", in: app)
        XCTAssertFalse(app.buttons["yearInReview.personal"].exists)
        comparison([
            ("selected.average", "Keine Note"), ("previous.films", "3 Filme"),
            ("previous.average", "7 von 10"), ("films", "3 Filme weniger")
        ], in: app)
        chooseEarlierYear(in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        waitLabel("shell.fixture.year.selected", equals: "Abgewählt", in: app)
    }
}

extension YearInReviewComparisonUITests: YearInReviewUIFlow {}

@MainActor
private extension YearInReviewComparisonUITests {
    func comparison(_ rows: [(String, String)], in app: XCUIApplication) {
        for (id, value) in rows { checkVisible("comparison.\(id)", value, in: app) }
    }

    func chooseEarlierYear(in app: XCUIApplication) {
        revealInViewport(yearControl(in: app), name: "Jahreswahl", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24, initiallyForward: false)
        selectYear("2025", in: app)
    }

    func openingID(in app: XCUIApplication) throws -> UUID {
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        let value = try XCTUnwrap(app.staticTexts["shell.fixture.statsPathCount"].value as? String)
        return try XCTUnwrap(UUID(uuidString: value))
    }

    func enterFromClub(in app: XCUIApplication) {
        let scroll = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        let button = app.buttons["shell.club.yearInReview"]
        revealInViewport(button, name: "Jahresrückblick", scroll: scroll, in: app, attempts: 40)
        XCTAssertEqual(button.label, "Jahresrückblick")
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.isEnabled)
        button.tap()
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
    }
}

private extension XCUIElement {
    /// Orientation requests can complete before the actual app window is laid out.
    @objc dynamic var reviewWindowAspect: String {
        let bounds = frame
        guard !bounds.isEmpty, bounds.width != bounds.height else { return "pending" }
        return bounds.width > bounds.height ? "landscape" : "portrait"
    }
}
#endif
