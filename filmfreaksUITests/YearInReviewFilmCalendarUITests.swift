#if targetEnvironment(simulator)
import Foundation
import XCTest

/// Every tap enters the production flow. Only the history and the two
/// image-provider callbacks are backed by the isolated test session.
final class YearInReviewFilmCalendarUITests: AppShellUITestCase, YearInReviewStoryUIFlow {
    private let march = ["2. März · Hafen", "9. März · Flut", "20. März · Nebel"]
    private let club = ["Brücke", "Hafen", "Flut", "Nebel", "Licht"]

    @MainActor
    func testClubFanCalendarAndAccessibleDayOrderUseOnlyDatedFilms() throws {
        let app = launchPosters()
        let opening = try openingID(in: app)
        checkMontage(club, in: app)
        capturePosters("Club-Einstieg", in: app)
        reportAction("start", in: app).tap()
        let stage = scene("opening", contains: "5 Filme im Club", in: app)
        waitForPosters(5, of: 5, on: stage)
        assertTitles(club, on: stage)
        XCTAssertTrue(stage.label.contains("10 Beiträge"))
        XCTAssertTrue(stage.label.contains("3 Mitgliedern"))
        capturePosters("Club-Vorspann", in: app)
        tapStory("next", in: app)
        checkMonth("März", number: 3, days: march, lead: "Stärkster Monat", in: app)
        checkChoices([1, 3, 8], in: app)
        capturePosters("Club-Maerz", in: app)
        tapStory("month.1", in: app)
        checkMonth("Januar", number: 1, days: ["17. Januar · Brücke"], lead: "Filmmonat", in: app)
        tapStory("month.8", in: app)
        checkMonth("August", number: 8, days: ["3. August · Licht"], lead: "Filmmonat", in: app)
        capturePosters("Club-August", in: app)
        tapStory("month.3", in: app)
        checkMonth("März", number: 3, days: march, lead: "Stärkster Monat", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testPersonalFanAndMonthsKeepTextOnlyNebelAndExcludeLicht() {
        let app = launchPosters()
        showPersonal(in: app)
        let mine = ["Brücke", "Hafen", "Flut", "Nebel"]
        checkMontage(mine, in: app)
        reportAction("start", in: app).tap()
        let stage = scene("opening", contains: "4 Filme mit deinem Beitrag", in: app)
        waitForPosters(4, of: 4, on: stage)
        assertTitles(mine, on: stage)
        XCTAssertTrue(stage.label.contains("3 Filme mit eigener Note"))
        capturePosters("Persoenlich-Vorspann", in: app)
        tapStory("next", in: app)
        checkMonth("März", number: 3, days: march, lead: "Stärkster Monat", in: app)
        checkChoices([1, 3], in: app)
        capturePosters("Persoenlich-Maerz", in: app)
        tapStory("month.1", in: app)
        checkMonth("Januar", number: 1, days: ["17. Januar · Brücke"], lead: "Filmmonat", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testFullPriorYearIncludesDecemberAndFourTiedMonths() {
        let app = launchPosters()
        selectYear("2025", in: app)
        let titles = ["Deich", "Sand", "Strand", "Eis"]
        checkMontage(titles, in: app)
        reportAction("start", in: app).tap()
        let stage = scene("opening", year: "2025", contains: "4 Filme im Club", in: app)
        waitForPosters(4, of: 4, on: stage)
        assertTitles(titles, on: stage)
        XCTAssertFalse(stage.label.contains("September"))
        XCTAssertFalse(stage.label.contains("2026"))
        tapStory("next", in: app)
        let tie = "Geteilte Spitze · 4 Monate"
        checkMonth("Februar", number: 2, year: "2025", days: ["1. Februar · Deich"], lead: tie, in: app)
        checkChoices([2, 5, 9, 12], in: app)
        tapStory("month.12", in: app)
        checkMonth("Dezember", number: 12, year: "2025", days: ["31. Dezember · Eis"], lead: tie, in: app)
        capturePosters("Vorjahr-Dezember", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testShortAndLongMonthsKeepTheSameCalendarEdges() throws {
        let app = launchPosters()
        let opening = try openingID(in: app)
        selectYear("2025", in: app)
        reportAction("start", in: app).tap()
        scene("opening", year: "2025", contains: "4 Filme im Club", in: app)
        tapStory("next", in: app)
        let lead = "Geteilte Spitze · 4 Monate"
        checkMonth("Februar", number: 2, year: "2025", days: ["1. Februar · Deich"], lead: lead, in: app)
        fixtureAction("year.narrow", in: app)
        waitLabel("shell.fixture.width", equals: "320", in: app)
        tapStory("month.5", in: app)
        checkMonth("Mai", number: 5, year: "2025", days: ["1. Mai · Sand"], lead: lead, in: app)
        let may = calendarColumn(in: app)
        captureCalendarWidth("Mai", in: app)
        for (number, name, day) in [(9, "September", "30. September · Strand"),
                                     (12, "Dezember", "31. Dezember · Eis"),
                                     (2, "Februar", "1. Februar · Deich"),
                                     (5, "Mai", "1. Mai · Sand")] {
            tapStory("month.\(number)", in: app)
            checkMonth(name, number: number, year: "2025", days: [day], lead: lead, in: app)
            compareCalendarColumn(with: may, month: name, in: app)
            if number == 9 { captureCalendarWidth("September", in: app) }
        }
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
    }

    @MainActor
    func testMissingPostersOnlyReachTheInjectedLoaderAfterAnExplicitTap() {
        let app = launchPosters(missing: true)
        checkMontage(club, missing: true, in: app)
        XCTAssertFalse(app.buttons["yearInReview.story.load"].exists)
        reportAction("start", in: app).tap()
        let stage = scene("opening", contains: "5 Filme im Club", in: app)
        waitForPosters(0, of: 5, on: stage)
        assertTitles(club, on: stage)
        capturePosters("Ohne-Bilder", in: app)
        tapStory("next", in: app)
        checkMonth("März", number: 3, days: march, lead: "Stärkster Monat", missing: true, in: app)
        tapStory("previous", in: app)
        let current = scene("opening", contains: "5 Filme im Club", in: app)
        waitForPosters(0, of: 5, on: current)
        let help = app.staticTexts["yearInReview.story.loadHelp"]
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        XCTAssertTrue(help.waitForExistence(timeout: 8))
        revealInViewport(help, name: "Bildpfade", scroll: scroll, in: app, attempts: 32)
        XCTAssertTrue(help.label.contains("Bildpfade") && help.label.contains("TMDB"))
        let action = storyButton("load", in: app)
        XCTAssertEqual(action.label, "Fehlende Bilder laden")
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
        action.tap()
        waitLabel("shell.fixture.year.posterRequests", equals: "5", in: app)
        waitForPosters(5, of: 5, on: current)
        XCTAssertTrue(action.waitForNonExistence(timeout: 8))
        assertTitles(club, on: current)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "5", in: app)
    }
}
#endif
