#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewClubScenesUITests {
    func openClub(_ option: String? = nil, missing: Bool = false, films: Int = 5,
                  chapters: Int = 6) -> XCUIApplication {
        let app = launchPosters(missing: missing, clubOption: option)
        reportAction("start", in: app).tap()
        let count = films == 1 ? "1 Film" : "\(films) Filme"
        scene("opening", contains: count + " im Club", in: app)
        progress(1, of: chapters, in: app)
        tapStory("next", in: app)
        let month = option == "single" ? "August" : option == "rounded" ? "Januar" : "März"
        scene("calendar", contains: month, in: app)
        progress(2, of: chapters, in: app)
        tapStory("next", in: app)
        progress(3, of: chapters, in: app)
        return app
    }
}

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func progress(_ index: Int, of total: Int = 6, in app: XCUIApplication) {
        waitLabel("yearInReview.story.progress", equals: "Kapitel \(index) von \(total)", in: app)
    }

    func jumpToChapter(_ chapter: String, in app: XCUIApplication) {
        if app.buttons["yearInReview.story.chapters"].exists { tapStory("chapters", in: app) }
        tapStory("chapter." + chapter, in: app)
    }

    func item(_ suffix: String, in app: XCUIApplication) -> XCUIElement {
        let id = "yearInReview.story." + suffix
        return app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @discardableResult
    func question(in app: XCUIApplication, missing: Bool = false, requests: String = "0") -> [String] {
        let header = scene("quiz", contains: "Wo wart ihr euch am wenigsten einig?", in: app)
        if missing {
            let help = app.staticTexts["yearInReview.story.loadHelp"]
            XCTAssertTrue(help.waitForExistence(timeout: 8))
            XCTAssertTrue(help.label.contains("Bildpfade") && help.label.contains("TMDB"))
        }
        waitForPosters(missing ? 0 : 3, of: 3, on: header)
        XCTAssertFalse(item("quiz.result.0", in: app).exists)
        let prefix = "yearInReview.story.quiz.choice."
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        let titles = choices.allElementsBoundByAccessibilityElement.map(\.label)
        XCTAssertEqual(titles.sorted(), ["Brücke", "Flut", "Hafen"])
        for name in titles { XCTAssertFalse(header.label.contains(name), header.label) }
        XCTAssertFalse(header.label.contains("Streuung"))
        var values = Set<String>()
        for (index, title) in titles.enumerated() {
            let button = app.buttons[prefix + String(index)]
            XCTAssertEqual(button.label, title)
            XCTAssertFalse(button.isSelected)
            values.insert(button.value as? String ?? "")
        }
        XCTAssertEqual(values, [""])
        let reveal = app.buttons["yearInReview.story.quiz.reveal"]
        XCTAssertEqual(reveal.label, "Auflösen")
        waitLabel("shell.fixture.year.posterRequests", equals: requests, in: app)
        return titles
    }

    func choose(_ title: String, order labels: [String], in app: XCUIApplication) throws {
        let index = try XCTUnwrap(labels.firstIndex(of: title))
        let button = storyButton("quiz.choice.\(index)", in: app)
        XCTAssertEqual(button.label, title)
        button.tap()
    }

    func noQuizButtons(in app: XCUIApplication) {
        let prefix = "yearInReview.story.quiz.choice."
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).count, 0)
        XCTAssertFalse(app.buttons["yearInReview.story.quiz.reveal"].exists)
    }
}

@MainActor
extension YearInReviewClubScenesUITests {
    func captureClub(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR04-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }

    func checkRelease(_ stage: String, in app: XCUIApplication) {
        let button = app.buttons["shell.fixture.year.releasePoster"]
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", stage),
                                                 object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 8), .completed)
    }

    func verifyNewRound(_ id: UUID, in app: XCUIApplication) throws {
        XCTAssertFalse(item("quiz.result.0", in: app).exists)
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        XCTAssertEqual(try openingID(in: app), id)
        checkVisible("films", "5 Filme", in: app, forward: false)
        reportAction("start", in: app).tap()
        scene("opening", contains: "11 Beiträge", in: app)
        jumpToChapter("quiz", in: app)
        question(in: app, missing: true, requests: "1")
        tapStory("quiz.reveal", in: app)
        resolved(in: app, missing: true)
        XCTAssertTrue(app.buttons["yearInReview.story.load"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.year.posterRequests", equals: "1", in: app)
    }
}
#endif
