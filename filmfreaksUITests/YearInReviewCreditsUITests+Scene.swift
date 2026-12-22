#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewCreditsUITests {
    enum Person: String {
        case liv = "Liv Berg", jonas = "Jonas Bell", ada = "Ada Winter"

        var films: [String] {
            switch self {
            case .liv: ["Brücke", "Flut", "Nebel"]
            case .jonas: ["Brücke", "Hafen", "Flut"]
            case .ada: ["Hafen", "Nebel"]
            }
        }

        var role: String { self == .ada ? "Regie" : "Besetzung" }
    }

    enum Images { case missing, posters, all }

    func enterCredits(large: Bool = false, in app: XCUIApplication) {
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
        showPersonal(in: app)
        reportAction("start", in: app).tap()
        waitLabel("yearInReview.story.progress", equals: "Kapitel 1 von 7", in: app)
        if app.buttons["yearInReview.story.chapters"].exists {
            creditButton("chapters", large: large, in: app).tap()
        }
        let link = creditButton("chapter.credits", large: large, in: app)
        XCTAssertEqual(link.label, "Kapitel 5, Schon wieder du!")
        link.tap()
        waitLabel("yearInReview.story.progress", equals: "Kapitel 5 von 7", in: app)
    }

    func creditButton(_ id: String, large: Bool, in app: XCUIApplication) -> XCUIElement {
        if large {
            let button = app.buttons["yearInReview.story." + id]
            let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
            revealForMeasurement(button, scroll: app.scrollViews["yearInReview.story.scroll"], below: header,
                                 in: app, attempts: 40, centerWrappedStats: true)
        }
        return storyButton(id, in: app)
    }
}

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func checkCredits(_ person: YearInReviewCreditsUITests.Person, images: YearInReviewCreditsUITests.Images = .all,
                      large: Bool = false, in app: XCUIApplication) {
        if large {
            let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
            let selection = app.descendants(matching: .any).matching(identifier: "yearInReview.story.credits").firstMatch
            revealForMeasurement(selection, scroll: app.scrollViews["yearInReview.story.scroll"], below: header,
                                 in: app, centerWrappedStats: true)
        }
        let head = scene("credits", contains: person.rawValue, in: app)
        let count = person.films.count
        let note = "2026 · Schon wieder du! · \(person.rawValue) · \(person.role) · \(count) Filme mit deinem Beitrag"
        XCTAssertEqual(head.label, person == .ada ? note : note + " · Gleichstand · 2 Personen")
        let ready = images == .missing ? 0 : count
        let portraits = person == .ada ? 1 : 2
        let noun = portraits == 1 ? "Porträt" : "Porträts"
        let present = images == .all ? portraits : 0
        let status = "\(ready) von \(count) Plakaten · \(present) von \(portraits) \(noun)"
        waitValue(head, equals: status)
        let prefix = "yearInReview.story.credits."
        for (role, label) in [("cast", "Besetzung"), ("directors", "Regie")] {
            let button = app.buttons[prefix + "role." + role]
            XCTAssertEqual(button.label, label)
            XCTAssertEqual(button.isSelected, person.role == label)
        }
        let candidates = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix + "person."))
        XCTAssertEqual(candidates.count, person == .ada ? 0 : 2)
        if person != .ada {
            for (index, actor) in [YearInReviewCreditsUITests.Person.liv, .jonas].enumerated() {
                let button = app.buttons[prefix + "person.\(index)"]
                XCTAssertEqual(button.label, "\(actor.rawValue), Besetzung, 3 Filme mit deinem Beitrag")
                XCTAssertEqual(button.isSelected, person == actor)
            }
        }
        let titles = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", prefix + "film.")
        )
        XCTAssertEqual(titles.count, count)
        for (index, title) in person.films.enumerated() {
            let item = titles.matching(identifier: prefix + "film.\(index)").firstMatch
            XCTAssertEqual(item.label, title)
        }
        if images == .all {
            XCTAssertTrue(app.buttons["yearInReview.story.load"].waitForNonExistence(timeout: 8))
            XCTAssertFalse(app.staticTexts["yearInReview.story.loadHelp"].exists)
        }
    }
}

@MainActor
extension YearInReviewCreditsUITests {
    func exposeTitles(_ person: Person, in app: XCUIApplication) {
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        for (index, title) in person.films.enumerated() {
            let id = "yearInReview.story.credits.film.\(index)"
            let item = app.descendants(matching: .any).matching(identifier: id).firstMatch
            revealForMeasurement(item, scroll: scroll, below: header, in: app, centerWrappedStats: true)
            XCTAssertEqual(item.label, title)
        }
    }
}
#endif
