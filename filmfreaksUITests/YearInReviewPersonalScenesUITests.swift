#if targetEnvironment(simulator)
import Foundation
import XCTest

/// Exercise the published personal report through the isolated statistics route.
final class YearInReviewPersonalScenesUITests: AppShellUITestCase, YearInReviewStoryUIFlow {
    @MainActor
    func testRememberedVerdictTwinAndPrizeKeepThePersonalCardPrivate() throws {
        let app = openPersonal()
        let opening = try openingID(in: app)
        question(in: app)
        capturePersonal("Erinnerung", in: app)
        tapStory("grade.1", in: app)
        resolved("Richtig getippt!", in: app)
        capturePersonal("Vergleich", in: app)
        showTwin(in: app)
        capturePersonal("Filmzwilling", in: app)
        showPrize(in: app)
        capturePersonal("Hoechste-Note", in: app)
        checkPersonalCard(in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testWrongGuessSurvivesNavigationAndRetryRotatesTheCorrectButton() {
        let app = openPersonal()
        question(in: app)
        tapStory("grade.0", in: app)
        resolved("Daneben!", in: app)
        showTwin(in: app)
        tapStory("previous", in: app)
        resolved("Daneben!", in: app)
        let retry = storyButton("retryMemory", in: app)
        XCTAssertEqual(retry.label, "Noch einmal raten")
        retry.tap()
        question(position: 2, in: app)
        tapStory("grade.2", in: app)
        resolved("Richtig getippt!", in: app)
        tapStory("allNumbers", in: app)
        assertNumbers("personal.films", count: "4 Filme", in: app)
        checkVisible("personal.average", "7,667 von 10", in: app)
        checkVisible("personal.difference.basis.0",
                     "Du hast mit 6 bewertet. Der Schnitt aus 2 anderen Bewertungen liegt bei 9.", in: app)
    }

    @MainActor
    func testUnansweredChoicesStayStableAndRevealWorksWithoutArtwork() {
        let app = openPersonal(missing: true)
        let order = question(missing: true, in: app)
        capturePersonal("Ohne-Cover", in: app)
        XCTAssertEqual(app.buttons["yearInReview.story.next"].label, "Überspringen")
        showTwin(in: app)
        tapStory("previous", in: app)
        let returned = question(missing: true, in: app)
        XCTAssertEqual(returned, order)
        tapStory("revealMemory", in: app)
        resolved(missing: true, in: app)
        XCTAssertTrue(app.buttons["yearInReview.story.load"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testIntegralCriteriaAreRevealedDirectlyAndRetainTheirSourceAtThePrize() {
        let app = openPersonal("rounded", films: 2, numeric: 2, chapters: 5)
        scene("memory", contains: "Dein größter Abstand", in: app)
        noQuestion(in: app)
        XCTAssertFalse(app.buttons["yearInReview.story.retryMemory"].exists)
        result("memory", contains: ["Brücke", "10 von 10", "aus deinen Kriterien",
                                     "Eine andere Bewertung", "3,81 von 10", "6,19 Punkte höher"], in: app)
        capturePersonal("Kriterien", in: app)
        tapStory("next", in: app)
        progress(4, of: 5, in: app)
        scene("personalAward", contains: "Deine höchste Note", in: app)
        for (index, film) in ["Brücke", "Hafen"].enumerated() {
            result("personalAward", at: index, contains: [film, "10 von 10", "aus deinen Kriterien"], in: app)
        }
    }

    @MainActor
    func testOnlyNumericFilmWithAnotherTextContributionHasNoQuizOrTwin() {
        let app = openPersonal("onlyGrade", films: 2, numeric: 1, chapters: 4)
        scene("personalAward", contains: "Dein einziger Film mit Note", in: app)
        noQuestion(in: app)
        result("personalAward", contains: ["Hafen", "6 von 10", "Fazit"], in: app)
        XCTAssertFalse(item("personalAward.result.1", in: app).exists)
        tapStory("next", in: app)
        progress(4, of: 4, in: app)
        scene("finale", contains: "Jahreskarte", in: app)
    }

    @MainActor
    func testFiveEqualGapsAndPrizesKeepThreeExamplesAndTheRealCount() {
        let app = openPersonal("tied", films: 5, numeric: 5, chapters: 5)
        scene("memory", contains: "Gleichstand · 5 Filme", in: app)
        tapStory("revealMemory", in: app)
        checkTie("memory", in: app)
        tapStory("next", in: app)
        progress(4, of: 5, in: app)
        checkTie("personalAward", in: app)
    }

    @MainActor
    func testProfileRoundTripRetiresTheAnswerAndRequiresAnotherPersonalChoice() throws {
        let app = openPersonal()
        let opening = try openingID(in: app)
        question(in: app)
        tapStory("grade.1", in: app)
        resolved("Richtig getippt!", in: app)
        for code in ["B", "A"] {
            fixtureAction("year.select" + code, in: app)
            checkClub(year: "2026", films: "5 Filme", in: app)
            checkProfile(code, selected: code, in: app)
            XCTAssertFalse(item("memory.result.0", in: app).exists)
            XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        }
        beginPersonal(in: app)
        question(in: app)
        XCTAssertEqual(try openingID(in: app), opening)
    }

    @MainActor
    func testLargestTypeAndReducedMotionKeepEveryGradeAndBothScoresReachable() {
        let app = openPersonal("accessible")
        let labels = question(in: app)
        for (index, label) in labels.enumerated() {
            let choice = largeButton("grade.\(index)", in: app)
            XCTAssertEqual(choice.label, label)
        }
        capturePersonal("Grosse-Schrift", in: app)
        largeButton("revealMemory", in: app).tap()
        resolved(in: app)
        XCTAssertEqual(largeButton("retryMemory", in: app).label, "Noch einmal raten")
        showTwin(in: app)
        showPrize(in: app)
    }
}
#endif
