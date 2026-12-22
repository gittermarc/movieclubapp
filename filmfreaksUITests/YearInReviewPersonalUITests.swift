#if targetEnvironment(simulator)
import Foundation
import XCTest

final class YearInReviewPersonalUITests: AppShellUITestCase {
    @MainActor
    func testRenamedTwinAtZeroDistanceUsesTheNewRosterInTheSameOpening() throws {
        let app = launchPosters(clubOption: "unanimous")
        let opening = try openingID(in: app)
        showPersonal(in: app)
        for name in ["B", "Ben"] {
            if name == "Ben" {
                fixtureAction("year.renameB", in: app)
                XCTAssertTrue(app.staticTexts["yearInReview.personal.films"].waitForExistence(timeout: 8))
                checkProfile("A", selected: "A", in: app)
                assertYear("2026", in: app)
            }
            reportAction("start", in: app).tap()
            tapStory("next", in: app)
            scene("calendar", contains: "5 Filme mit eigener Note", in: app)
            tapStory("next", in: app)
            scene("twin", contains: "Dein Filmzwilling", in: app)
            let id = "yearInReview.story.twin.result.0"
            let row = app.descendants(matching: .any).matching(identifier: id).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 8))
            XCTAssertEqual(row.label, name + ". 5 gemeinsam benotete Filme. Mittlerer Abstand 0 Punkte.")
            XCTAssertEqual(try openingID(in: app), opening)
        }
    }

    @MainActor
    func testPersonalNumbersAndComparisonsUseTheSelectedProfile() {
        let app = launchStatistics(holdPeople: true)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        openReview(in: app)
        checkProfile("A", selected: "A", in: app)
        showPersonal(in: app)
        checkProfile("A", selected: "A", in: app)
        for (id, value) in [
            ("films", "4 Filme"), ("numeric", "3 Bewertungen mit Note"),
            ("average", "7,667 von 10"), ("busiest.0", "März · 3 Filme"),
            ("best.0", "Flut"), ("best.value.0", "9 von 10"),
            ("difference.0", "Hafen"), ("difference.value.0", "3 Punkte niedriger"),
            ("difference.basis.0", "Du hast mit 6 bewertet. Der Schnitt aus 2 anderen Bewertungen liegt bei 9."),
            ("peer.0", "B"), ("peer.value.0", "3 gemeinsame Filme · 1,333 Punkte Abstand"),
            ("genre.0", "Thriller · 3 Filme"), ("coverage", "Filme mit bekanntem Genre · 4 von 4"),
            ("director.coverage", "Filme mit Angaben · 0 von 4"),
            ("cast.empty", "Niemand ist mehrfach genannt."), ("cast.coverage", "Filme mit Angaben · 1 von 4")
        ] {
            checkVisible("personal.\(id)", value, in: app)
        }
        XCTAssertFalse(app.staticTexts["yearInReview.personal.cast.0"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.personal.peer.1"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.films"].exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        app.buttons["shell.fixture.stats.release"].tap()
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    func testProfileChangesClearOldDetailsAndRenameKeepsThePerspective() {
        let app = launchStatistics()
        openReview(in: app)
        showPersonal(in: app)
        checkProfile("A", selected: "A", in: app)
        checkVisible("personal.average", "7,667 von 10", in: app)
        fixtureAction("year.rename", in: app)
        checkProfile("Alex", selected: "A", in: app)
        XCTAssertTrue(app.navigationBars["Mein Jahr"].exists)
        XCTAssertFalse(app.staticTexts["Profil · A"].exists)
        checkVisible("personal.average", "7,667 von 10", in: app)

        fixtureAction("year.selectB", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkProfile("B", selected: "B", in: app)
        XCTAssertFalse(app.staticTexts["Profil · Alex"].exists)
        showPersonal(in: app)
        checkVisible("personal.average", "9 von 10", in: app)
        checkVisible("personal.best.0", "Brücke", in: app)
        XCTAssertFalse(app.staticTexts["7,667 von 10"].exists)

        fixtureAction("year.selectC", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkProfile("C", selected: "C", in: app)
        showPersonal(in: app)
        // The text on Brücke contributes a film, never a third number.
        checkVisible("personal.films", "3 Filme", in: app)
        checkVisible("personal.numeric", "2 Bewertungen mit Note", in: app)
        checkVisible("personal.average", "9,5 von 10", in: app)
        checkVisible("personal.best.0", "Hafen", in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.personal.peer.0"].exists)
    }

    @MainActor
    func testPerspectivesPreserveTheYearAndMissingProfileKeepsTheClub() {
        let app = launchStatistics()
        openReview(in: app)
        selectYear("2025", in: app)
        showPersonal(in: app)
        assertYear("2025", in: app)
        checkVisible("personal.average", "6,5 von 10", in: app)
        tapPerspective("club", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        checkProfile("A", selected: "A", in: app)
        showPersonal(in: app)
        fixtureAction("year.selectC", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        checkProfile("C", selected: "C", in: app)
        showPersonal(in: app)
        assertYear("2025", in: app)
        checkVisible("personal.films", "0 Filme", in: app)
        checkVisible("personal.empty", "Für dieses Jahr gibt es noch keinen Beitrag von dir.", in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.personal.average"].exists)

        fixtureAction("year.deselect", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        waitLabel("shell.fixture.year.selected", equals: "Abgewählt", in: app)
        XCTAssertFalse(app.buttons["yearInReview.personal"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.profile"].exists)
        checkVisible("noProfile", "Für „Mein Jahr“ wähle unter „Mehr“ im Menü „Mitglieder & Profil“ dein Profil aus.",
                     in: app, forward: false)
        revealInViewport(yearControl(in: app), name: "Jahreswahl", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24, initiallyForward: false)
        selectYear("2026", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        waitLabel("shell.fixture.year.selected", equals: "Abgewählt", in: app)
    }
}

extension YearInReviewPersonalUITests: YearInReviewStoryUIFlow {}

extension YearInReviewUIFlow where Self: AppShellUITestCase {
    @MainActor
    func tapPerspective(_ id: String, in app: XCUIApplication) {
        let button = app.buttons["yearInReview.\(id)"]
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        revealInViewport(button, name: "Perspektive", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24, initiallyForward: false)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
    }

    @MainActor
    func showPersonal(in app: XCUIApplication) {
        tapPerspective("personal", in: app)
        XCTAssertTrue(app.navigationBars["Mein Jahr"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["yearInReview.personal.films"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["shell.fixture.statsPathCount"].label, "1")
    }

    @MainActor
    func checkProfile(_ name: String, selected code: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.year.selected", equals: code, in: app)
        checkVisible("profile", "Profil · \(name)", in: app, forward: false)
    }

    @MainActor
    func checkClub(year: String, films: String, in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Unser Jahr"].waitForExistence(timeout: 8))
        assertYear(year, in: app)
        checkVisible("films", films, in: app, forward: false)
        let privateRows = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@",
                                                              "yearInReview.personal."))
        XCTAssertEqual(privateRows.count, 0)
        XCTAssertEqual(app.staticTexts["shell.fixture.statsPathCount"].label, "1")
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}
#endif
