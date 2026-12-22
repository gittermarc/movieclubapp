#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewPersonalScenesUITests {
    func openPersonal(_ option: String? = nil, missing: Bool = false, films: Int = 4,
                      numeric: Int = 3, chapters: Int = 6) -> XCUIApplication {
        let app = launchPosters(missing: missing, clubOption: option)
        beginPersonal(films: films, numeric: numeric, chapters: chapters, in: app)
        return app
    }

    func beginPersonal(films: Int = 4, numeric: Int = 3, chapters: Int = 6, in app: XCUIApplication) {
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
        showPersonal(in: app)
        reportAction("start", in: app).tap()
        let opening = scene("opening", contains: "\(films) Filme mit deinem Beitrag", in: app)
        let count = numeric == 1 ? "1 Film" : "\(numeric) Filme"
        XCTAssertTrue(opening.label.contains(count + " mit eigener Note"), opening.label)
        progress(1, of: chapters, in: app)
        tapStory("next", in: app)
        scene("calendar", contains: count + " mit eigener Note", in: app)
        tapStory("next", in: app)
        progress(3, of: chapters, in: app)
    }

    func progress(_ index: Int, of total: Int = 6, in app: XCUIApplication) {
        waitLabel("yearInReview.story.progress", equals: "Kapitel \(index) von \(total)", in: app)
    }

    func item(_ suffix: String, in app: XCUIApplication) -> XCUIElement {
        let id = "yearInReview.story." + suffix
        return app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func gradeButtons(in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "yearInReview.story.grade."))
    }

    @discardableResult
    func question(position: Int = 1, missing: Bool = false, in app: XCUIApplication) -> [String] {
        let heading = scene("memory", contains: "Was hast du ‚Hafen‘ gegeben?", in: app)
        XCTAssertTrue(heading.label.contains("Sichtung am 2. März 2026"), heading.label)
        XCTAssertTrue(heading.label.contains("Weißt du noch?"), heading.label)
        waitForPosters(missing ? 0 : 1, of: 1, on: heading)
        for clue in ["6 von 10", "9 von 10", "niedriger", "Fazit", "Richtig", "Daneben"] {
            XCTAssertFalse(heading.label.contains(clue), heading.label)
        }
        XCTAssertFalse(item("memory.result.0", in: app).exists)
        XCTAssertFalse(app.buttons["yearInReview.story.retryMemory"].exists)
        XCTAssertEqual(app.buttons["yearInReview.story.revealMemory"].label, "Auflösen")
        XCTAssertEqual(gradeButtons(in: app).count, 3)
        var order = [String]()
        let valid = Set((1..<11).map { "\($0) von 10" })
        for index in 0..<3 {
            let button = app.buttons["yearInReview.story.grade.\(index)"]
            let label = button.label
            XCTAssertTrue(valid.contains(label), label)
            XCTAssertFalse(button.isSelected)
            XCTAssertEqual(button.value as? String ?? "", "")
            order.append(label)
        }
        XCTAssertEqual(Set(order).count, 3)
        XCTAssertEqual(order.firstIndex(of: "6 von 10"), position)
        return order
    }

    func noQuestion(in app: XCUIApplication) {
        XCTAssertEqual(gradeButtons(in: app).count, 0)
        XCTAssertFalse(app.buttons["yearInReview.story.revealMemory"].exists)
    }

    /// Keep a full-width answer inside the visible area. The existing
    /// measurement helper drags in the free margin at accessibility sizes.
    func largeButton(_ action: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons["yearInReview.story." + action]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(button, scroll: app.scrollViews["yearInReview.story.scroll"],
                             below: header, in: app, attempts: 40, centerWrappedStats: true)
        return storyButton(action, in: app)
    }

    func capturePersonal(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR05-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
