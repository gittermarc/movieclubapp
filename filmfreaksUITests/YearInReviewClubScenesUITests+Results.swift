#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    @discardableResult
    func result(_ scene: String, at index: Int = 0, containing parts: [String],
                in app: XCUIApplication) -> XCUIElement {
        let name = "\(scene).result.\(index)"
        let row = item(name, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        revealInViewport(row, name: name, scroll: app.scrollViews["yearInReview.story.scroll"], in: app, attempts: 40)
        let text = row.label
        for part in parts { XCTAssertTrue(text.contains(part), text) }
        XCTAssertFalse(text.contains("Nur Text") || text.contains("Noch einmal sehen"), text)
        return row
    }

    func resolved(_ feedback: String? = nil, in app: XCUIApplication, missing: Bool = false) {
        let top = scene("quiz", contains: "Hier wart ihr euch am wenigsten einig.", in: app)
        if let feedback {
            XCTAssertTrue(top.label.contains(feedback), top.label)
        } else {
            XCTAssertFalse(top.label.contains("Richtig getippt!") || top.label.contains("Knapp daneben!"), top.label)
        }
        noQuizButtons(in: app)
        waitForPosters(missing ? 0 : 1, of: 1, on: top)
        result("quiz", containing: ["Hafen", "3 Einzelnoten", "Streuung 1,633", "6, 8, 10"], in: app)
        XCTAssertFalse(item("quiz.result.1", in: app).exists)
    }
}

@MainActor
extension YearInReviewClubScenesUITests {
    func checkTie(_ chapter: String, in app: XCUIApplication) {
        let noun = chapter == "genres" ? "Genres" : "Filme"
        let top = scene(chapter, contains: "Gleichstand · 5 " + noun, in: app)
        XCTAssertTrue(top.label.contains("davon 3 Beispiele"), top.label)
        waitForPosters(3, of: 3, on: top)
        let titles = chapter == "genres" ? ["Abenteuer", "Animation", "Drama"] : ["Brücke", "Hafen", "Flut"]
        for (index, title) in titles.enumerated() {
            result(chapter, at: index, containing: [title], in: app)
        }
        let prefix = "yearInReview.story.\(chapter).result."
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        XCTAssertEqual(rows.count, 3)
    }
}

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func showThriller(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(4, in: app)
        let genre = scene("genres", contains: "Unsere Filmwelt", in: app)
        XCTAssertTrue(genre.label.contains("Filme mit bekanntem Genre · 4 von 5"), genre.label)
        waitForPosters(3, of: 3, on: genre)
        let row = result("genres", containing: ["Thriller", "3 von 5 Filmen", "Brücke", "Hafen", "Nebel"], in: app)
        XCTAssertFalse(row.label.contains("Flut") || row.label.contains("Licht"))
    }

    func showAward(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(5, in: app)
        let award = scene("award", contains: "Euer Spitzenfilm", in: app)
        waitForPosters(1, of: 1, on: award)
        result("award", containing: ["Flut", "9 von 10", "3 Fazitstimmen", "Drei Stimmen. Dreimal die 9."], in: app)
    }
}

@MainActor
extension YearInReviewClubScenesUITests {
    func checkCardAfterQuiz(in app: XCUIApplication) {
        tapStory("next", in: app)
        scene("finale", contains: "Jahreskarte", in: app)
        progress(6, in: app)
        tapStory("card", in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        for id in ["month", "genre", "average", "title"] {
            let option = app.buttons["yearInReview.card." + id]
            revealInViewport(option, name: id, scroll: editor, in: app, attempts: 40)
            XCTAssertTrue(option.isEnabled)
            XCTAssertEqual(option.isSelected, id == "month" || id == "genre")
        }
        let text = app.staticTexts["yearInReview.card.text"]
        revealInViewport(text, name: "Kartentext", scroll: editor, in: app, attempts: 40)
        let expected = ["The Movie Club", "Unser Jahr 2026", "Stand 30. September 2026", "Filme im Club · 5",
                        "Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"]
        XCTAssertEqual(text.label.replacingOccurrences(of: "\n", with: " "), expected.joined(separator: " "))
        XCTAssertFalse(app.sheets.firstMatch.exists)
        let back = app.buttons["yearInReview.card.close"]
        revealInViewport(back, name: "Zurück", scroll: editor, in: app, attempts: 40, initiallyForward: false).tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 8))
        scene("finale", contains: "Jahreskarte", in: app)
    }
}
#endif
