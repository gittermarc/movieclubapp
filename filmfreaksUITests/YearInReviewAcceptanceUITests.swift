#if targetEnvironment(simulator)
import Foundation
import UIKit
import XCTest

/// The journeys execute the same checks as the focused UI cases. Each journey
/// owns one application launch and stays in the original statistics opening.
protocol YearInReviewAcceptanceChecks: YearInReviewStoryUIFlow {}

extension YearInReviewClubScenesUITests: YearInReviewAcceptanceChecks {}
extension YearInReviewCreditsUITests: YearInReviewAcceptanceChecks {}
extension YearInReviewFilmCalendarUITests: YearInReviewAcceptanceChecks {}
extension YearInReviewTicketUITests: YearInReviewAcceptanceChecks {}

final class YearInReviewAcceptanceUITests: AppShellUITestCase, YearInReviewAcceptanceChecks {
    @MainActor
    func testClubFromOpeningToNumbersAndStatistics() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = enterFromClub(posters: true)
        let opening = try openingID(in: app)
        checkVisible("cutoff", "Bis 30. September 2026", in: app, forward: false)
        startCalendar(personal: false, in: app)
        tapStory("month.8", in: app)
        checkMonth("August", number: 8, days: ["3. August · Licht"], lead: "Filmmonat", in: app)
        try replayClubQuiz(in: app)
        showThriller(in: app)
        showAward(in: app)
        openFinalCard(chapters: 6, in: app)
        verifyHandoff(personal: false, withCover: false, in: app)
        closeCardAndShowNumbers(personal: false, in: app)
        try verifyClubReturn(opening, in: app)
    }

    @MainActor
    func testPersonalFromMemoryToReleasedStory() throws {
        let app = enterFromFilteredStatistics()
        let opening = try openingID(in: app)
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
        showPersonal(in: app)
        startCalendar(personal: true, in: app)
        try recallHafenAndCheckTwin(in: app)
        checkCastAndDirector(in: app)
        tapStory("next", in: app)
        progress(6, of: 7, in: app)
        let award = scene("personalAward", contains: "Deine höchste Note", in: app)
        waitForPosters(1, of: 1, on: award)
        result("personalAward", containing: ["Flut", "9 von 10", "Fazit", "Sichtung am 9. März 2026"], in: app)
        openFinalCard(chapters: 7, in: app)
        try shareThenRemoveCover(in: app)
        closeCardAndShowNumbers(personal: true, in: app)
        checkVisible("personal.average", "7,667 von 10", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        returnToStatistics(personal: true, in: app)
        requests(in: app)
    }

    @MainActor
    func testWideIndexSurvivesNarrowingAndRestoresSelection() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Nur für iPad.")
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = enterFromClub(posters: true)
        let opening = try openingID(in: app)
        rotate(.landscapeLeft, in: app)
        reportAction("start", in: app).tap()
        let first = scene("opening", contains: "5 Filme im Club", in: app)
        checkWideIndex(nextTo: first, selected: "opening", in: app)
        tapStory("chapter.calendar", in: app)
        progress(2, in: app)
        tapStory("month.8", in: app)
        try verifyCalendarAcrossWidths(opening, in: app)
    }
}
#endif
