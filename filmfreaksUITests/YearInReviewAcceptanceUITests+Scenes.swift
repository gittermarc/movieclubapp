#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceUITests {
    func startCalendar(personal: Bool, in app: XCUIApplication) {
        let titles = ["Brücke", "Hafen", "Flut", "Nebel"] + (personal ? [] : ["Licht"])
        let chapters = personal ? 7 : 6
        checkMontage(titles, in: app)
        reportAction("start", in: app).tap()
        progress(1, of: chapters, in: app)
        let count = personal ? "4 Filme mit deinem Beitrag" : "5 Filme im Club"
        let first = scene("opening", contains: count, in: app)
        XCTAssertTrue(first.label.contains(personal ? "3 Filme mit eigener Note" : "10 Beiträge"))
        waitForPosters(titles.count, of: titles.count, on: first)
        assertTitles(titles, on: first)
        tapStory("next", in: app)
        progress(2, of: chapters, in: app)
        let days = ["2. März · Hafen", "9. März · Flut", "20. März · Nebel"]
        checkMonth("März", number: 3, days: days, lead: "Stärkster Monat", in: app)
        checkChoices(personal ? [1, 3] : [1, 3, 8], in: app)
    }

    /// The first answer remains resolved until the user starts a new round.
    func replayClubQuiz(in app: XCUIApplication) throws {
        tapStory("next", in: app)
        progress(3, in: app)
        let initial = question(in: app)
        try choose("Flut", order: initial, in: app)
        resolved("Knapp daneben!", in: app)
        jumpToChapter("finale", in: app)
        progress(6, in: app)
        tapStory("restart", in: app)
        progress(1, in: app)
        jumpToChapter("quiz", in: app)
        progress(3, in: app)
        let replay = question(in: app)
        XCTAssertNotEqual(initial.firstIndex(of: "Hafen"), replay.firstIndex(of: "Hafen"))
        try choose("Hafen", order: replay, in: app)
        resolved("Richtig getippt!", in: app)
    }

    func recallHafenAndCheckTwin(in app: XCUIApplication) throws {
        tapStory("next", in: app)
        progress(3, of: 7, in: app)
        let prompt = scene("memory", contains: "Was hast du ‚Hafen‘ gegeben?", in: app)
        waitForPosters(1, of: 1, on: prompt)
        XCTAssertFalse(prompt.label.contains("6 von 10") || prompt.label.contains("9 von 10"))
        let indices = (0..<3).filter { app.buttons["yearInReview.story.grade.\($0)"].label == "6 von 10" }
        XCTAssertEqual(indices.count, 1)
        let choice = try XCTUnwrap(indices.first)
        tapStory("grade.\(choice)", in: app)
        let memory = scene("memory", contains: "Dein größter Abstand", in: app)
        XCTAssertTrue(memory.label.contains("Richtig getippt!"))
        XCTAssertFalse(app.buttons["yearInReview.story.grade.\(choice)"].exists)
        result("memory", containing: ["Hafen", "Deine Note 6 von 10", "Fazit",
                                      "Durchschnitt der anderen 9 von 10 aus 2 Bewertungen",
                                      "3 Punkte niedriger", "Sichtung am 2. März 2026"], in: app)
        tapStory("next", in: app)
        progress(4, of: 7, in: app)
        scene("twin", contains: "Dein Filmzwilling", in: app)
        let twin = result("twin", containing: ["3 gemeinsam benotete Filme", "Mittlerer Abstand 1,333 Punkte"],
                          in: app)
        XCTAssertTrue(twin.label.hasPrefix("B."), twin.label)
        XCTAssertFalse(app.buttons["yearInReview.story.load"].exists)
    }

    func checkCastAndDirector(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(5, of: 7, in: app)
        checkCredits(.liv, in: app)
        tapStory("credits.person.1", in: app)
        checkCredits(.jonas, in: app)
        tapStory("credits.role.directors", in: app)
        checkCredits(.ada, in: app)
        requests(in: app)
    }
}
#endif
