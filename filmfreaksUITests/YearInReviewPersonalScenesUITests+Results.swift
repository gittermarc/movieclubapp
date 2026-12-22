#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewPersonalScenesUITests {
    @discardableResult
    func result(_ chapter: String, at index: Int = 0, contains parts: [String],
                in app: XCUIApplication) -> XCUIElement {
        let name = "\(chapter).result.\(index)"
        let row = item(name, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        revealInViewport(row, name: name, scroll: app.scrollViews["yearInReview.story.scroll"], in: app, attempts: 40)
        let text = row.label
        for part in parts { XCTAssertTrue(text.contains(part), text) }
        XCTAssertFalse(text.contains("Nur Text") || text.contains("Noch einmal sehen"), text)
        return row
    }

    func resolved(_ feedback: String? = nil, missing: Bool = false, in app: XCUIApplication) {
        let top = scene("memory", contains: "Dein größter Abstand", in: app)
        if let feedback {
            XCTAssertTrue(top.label.contains(feedback), top.label)
        } else {
            XCTAssertFalse(top.label.contains("Richtig getippt!") || top.label.contains("Daneben!"), top.label)
        }
        noQuestion(in: app)
        waitForPosters(missing ? 0 : 1, of: 1, on: top)
        result("memory", contains: ["Hafen", "Deine Note 6 von 10", "Fazit",
                                    "Durchschnitt der anderen 9 von 10 aus 2 Bewertungen",
                                    "3 Punkte niedriger", "Sichtung am 2. März 2026"], in: app)
        XCTAssertFalse(item("memory.result.1", in: app).exists)
    }

    func showTwin(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(4, in: app)
        scene("twin", contains: "Dein Filmzwilling", in: app)
        let row = result("twin", contains: ["3 gemeinsam benotete Filme", "Mittlerer Abstand 1,333 Punkte"], in: app)
        XCTAssertTrue(row.label.hasPrefix("B."), row.label)
        XCTAssertFalse(row.label.contains("%"))
        XCTAssertFalse(item("twin.result.1", in: app).exists)
        XCTAssertFalse(app.buttons["yearInReview.story.load"].exists)
    }

    func showPrize(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(5, in: app)
        let head = scene("personalAward", contains: "Deine höchste Note", in: app)
        waitForPosters(1, of: 1, on: head)
        result("personalAward", contains: ["Flut", "9 von 10", "Fazit", "Sichtung am 9. März 2026"], in: app)
        XCTAssertFalse(item("personalAward.result.1", in: app).exists)
    }

    func checkTie(_ chapter: String, in app: XCUIApplication) {
        let top = scene(chapter, contains: "Gleichstand · 5 Filme, davon 3 Beispiele", in: app)
        waitForPosters(3, of: 3, on: top)
        if chapter == "personalAward" { capturePersonal("Gleichstand", in: app) }
        for (index, title) in ["Brücke", "Hafen", "Flut"].enumerated() {
            let comparison = chapter == "memory" ? ["Eine andere Bewertung mit 10 von 10", "4 Punkte niedriger"] : []
            result(chapter, at: index, contains: [title, "6 von 10", "Fazit"] + comparison, in: app)
        }
        let prefix = "yearInReview.story.\(chapter).result."
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        XCTAssertEqual(rows.count, 3)
    }

    func checkPersonalCard(in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(6, in: app)
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("card", in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        for id in ["month", "genre", "average", "title"] {
            let option = app.buttons["yearInReview.card." + id]
            revealForMeasurement(option, scroll: editor, below: header, in: app, centerWrappedStats: true)
            XCTAssertTrue(option.isEnabled)
            XCTAssertEqual(option.isSelected, id == "month" || id == "genre")
        }
        let text = app.staticTexts["yearInReview.card.text"]
        revealInViewport(text, name: "Kartentext", scroll: editor, in: app, attempts: 40)
        let expected = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026", "Filme mit meinem Beitrag · 4",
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
