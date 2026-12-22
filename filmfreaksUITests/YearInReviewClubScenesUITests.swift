#if targetEnvironment(simulator)
import Foundation
import XCTest

final class YearInReviewClubScenesUITests: AppShellUITestCase, YearInReviewStoryUIFlow {
    @MainActor
    func testCorrectChoiceGenreAndAwardDoNotChangeDefaultCardContent() throws {
        let app = openClub()
        let opening = try openingID(in: app)
        let order = question(in: app)
        captureClub("Raetsel", in: app)
        try choose("Hafen", order: order, in: app)
        resolved("Richtig getippt!", in: app)
        captureClub("Treffer", in: app)
        showThriller(in: app)
        captureClub("Filmwelt", in: app)
        showAward(in: app)
        captureClub("Auszeichnung", in: app)
        checkCardAfterQuiz(in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    @MainActor
    func testWrongChoiceStillRevealsHafenUntilAnExplicitReplay() throws {
        let app = openClub()
        let order = question(in: app)
        try choose("Flut", order: order, in: app)
        resolved("Knapp daneben!", in: app)
        captureClub("Fehlversuch", in: app)
        tapStory("next", in: app)
        progress(4, in: app)
        tapStory("previous", in: app)
        resolved("Knapp daneben!", in: app)
        jumpToChapter("finale", in: app)
        progress(6, in: app)
        tapStory("restart", in: app)
        progress(1, in: app)
        jumpToChapter("quiz", in: app)
        let replay = question(in: app)
        XCTAssertNotEqual(replay.firstIndex(of: "Hafen"), order.firstIndex(of: "Hafen"))
    }

    @MainActor
    func testSkipThenRevealWithoutGuessUsesOnlyTheCurrentMissingCover() {
        let app = openClub(missing: true)
        let before = question(in: app, missing: true)
        captureClub("Ohne-Cover", in: app)
        let skip = storyButton("next", in: app)
        XCTAssertEqual(skip.label, "Überspringen")
        skip.tap()
        progress(4, in: app)
        tapStory("previous", in: app)
        let returned = question(in: app, missing: true)
        XCTAssertEqual(before, returned)
        tapStory("quiz.reveal", in: app)
        resolved(in: app, missing: true)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
        tapStory("load", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "1", in: app)
        resolved(in: app)
        XCTAssertTrue(app.buttons["yearInReview.story.load"].waitForNonExistence(timeout: 8))
    }

    @MainActor
    func testRatingReplacesTheStoryWhileAResolutionImageIsHeld() throws {
        let app = openClub("hold", missing: true)
        let id = try openingID(in: app)
        question(in: app, missing: true)
        tapStory("quiz.reveal", in: app)
        resolved(in: app, missing: true)
        tapStory("load", in: app)
        checkRelease("held", in: app)
        fixtureAction("year.save", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkVisible("basis", "9 Zahlen aus 11 Beiträgen", in: app)
        fixtureAction("year.releasePoster", in: app)
        checkRelease("returned", in: app)
        try verifyNewRound(id, in: app)
    }

    @MainActor
    func testLargestTypeAndReducedMotionKeepEveryChoiceReachable() throws {
        let app = openClub("accessible")
        let order = question(in: app)
        for (index, title) in order.enumerated() {
            let choice = storyButton("quiz.choice.\(index)", in: app)
            XCTAssertEqual(choice.label, title)
        }
        try choose("Hafen", order: order, in: app)
        resolved("Richtig getippt!", in: app)
        captureClub("Grosse-Schrift", in: app)
        tapStory("next", in: app)
        result("genres", containing: ["Thriller", "3 von 5 Filmen"], in: app)
        tapStory("next", in: app)
        result("award", containing: ["Flut", "9 von 10"], in: app)
        tapStory("allNumbers", in: app)
        assertNumbers("films", count: "5 Filme", in: app)
    }

    @MainActor
    func testFiveWayTiesRetainTheirSizeAndThreeExamplesPerChapter() {
        let app = openClub("tied")
        checkTie("quiz", in: app)
        noQuizButtons(in: app)
        tapStory("next", in: app)
        checkTie("genres", in: app)
        tapStory("next", in: app)
        checkTie("award", in: app)
        scene("award", contains: "Eure Spitzenfilme", in: app)
        captureClub("Geteilte-Spitze", in: app)
    }

    @MainActor
    func testSharedGenresAndMixedNineAreNotAUnanimousVote() {
        let app = openClub("overlap")
        question(in: app)
        tapStory("next", in: app)
        let genres = scene("genres", contains: "Gleichstand · 2 Genres", in: app)
        XCTAssertTrue(genres.label.contains("Filme mit bekanntem Genre · 4 von 5"))
        result("genres", containing: ["Drama", "3 von 5 Filmen", "Brücke", "Hafen", "Flut"], in: app)
        result("genres", at: 1, containing: ["Thriller", "3 von 5 Filmen", "Brücke", "Hafen", "Nebel"], in: app)
        tapStory("next", in: app)
        let row = result("award", containing: ["Flut", "9 von 10", "3 Fazitstimmen"], in: app)
        XCTAssertFalse(row.label.contains("Dreimal die 9"))
    }

    @MainActor
    func testCloseMeansDoNotCauseAFalseTieOrAnUnknownGenreChapter() {
        let app = openClub("rounded", films: 2, chapters: 5)
        result("quiz", containing: ["Brücke", "2 Einzelnoten"], in: app)
        noQuizButtons(in: app)
        tapStory("next", in: app)
        progress(4, of: 5, in: app)
        scene("award", contains: "Euer Spitzenfilm", in: app)
        result("award", containing: ["Hafen", "6,944 von 10", "2 Kriterienwerte"], in: app)
        XCTAssertFalse(item("award.result.1", in: app).exists)
    }

    @MainActor
    func testOneUnratedFilmHasOnlyOpeningCalendarAndCard() {
        let app = openClub("single", films: 1, chapters: 3)
        scene("finale", contains: "Jahreskarte", in: app)
        noQuizButtons(in: app)
        XCTAssertFalse(app.buttons["yearInReview.story.next"].exists)
    }

    @MainActor
    func testIdenticalVotesAndUnknownGenreLeadStraightToTheSharedAward() {
        let app = openClub("unanimous", chapters: 4)
        checkTie("award", in: app)
        noQuizButtons(in: app)
        tapStory("next", in: app)
        progress(4, of: 4, in: app)
        scene("finale", contains: "Jahreskarte", in: app)
    }

    @MainActor
    func testDuplicateAlternativesByTitleShowTheEvidenceWithoutGuessing() {
        resolved(in: openClub("titles"))
    }

    @MainActor
    func testDuplicateAlternativesByPosterShowTheEvidenceWithoutGuessing() {
        resolved(in: openClub("covers"))
    }
}
#endif
