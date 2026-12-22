#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func waitValue(_ element: XCUIElement, equals expected: String) {
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected),
                                              object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 8), .completed, expected)
    }

    /// Arrays are sorted in the fixture, preserving multiplicity but ignoring
    /// which of the two allowed workers returned first.
    func requests(ids: String = "", photos: String = "", posters: Int = 0, cancelled: Bool = false,
                  in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: String(posters), in: app)
        let expected = "ids[\(ids)] photos[\(photos)] cancelled[\(cancelled)]"
        waitValue(app.staticTexts["shell.fixture.year.portraits"], equals: expected)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}

@MainActor
extension YearInReviewCreditsUITests {
    func releaseState(_ value: String, in app: XCUIApplication) {
        waitValue(app.buttons["shell.fixture.year.releasePerson"], equals: value)
    }

    func checkNotice(_ person: Person, in app: XCUIApplication) {
        let help = app.staticTexts["yearInReview.story.loadHelp"]
        XCTAssertTrue(help.waitForExistence(timeout: 8))
        let ids = person == .ada ? "Personen-ID 66003" : "Personen-IDs 66001, 66002"
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", ids),
                                                object: help)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 8), .completed, help.label)
        XCTAssertTrue(help.label.contains("TMDB") && help.label.contains("Bildpfade"))
        for id in ["66001", "66002", "66003"] {
            XCTAssertEqual(help.label.contains(id), ids.contains(id))
        }
        XCTAssertEqual(app.buttons["yearInReview.story.load"].label, "Fehlende Bilder laden")
    }

    func checkCardAfterCredits(in app: XCUIApplication) {
        tapStory("next", in: app)
        waitLabel("yearInReview.story.progress", equals: "Kapitel 6 von 7", in: app)
        scene("personalAward", contains: "Deine höchste Note", in: app)
        tapStory("next", in: app)
        waitLabel("yearInReview.story.progress", equals: "Kapitel 7 von 7", in: app)
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("card", in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        let text = app.staticTexts["yearInReview.card.text"]
        revealInViewport(text, name: "Persönliche Jahreskarte", scroll: editor, in: app, attempts: 40)
        let expected = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026", "Filme mit meinem Beitrag · 4",
                        "Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"]
        XCTAssertEqual(text.label.replacingOccurrences(of: "\n", with: " "), expected.joined(separator: " "))
        for person in [Person.liv, .jonas, .ada] {
            XCTAssertFalse(editor.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS %@", person.rawValue)).firstMatch.exists)
        }
        XCTAssertFalse(app.sheets.firstMatch.exists)
        requests(in: app)
    }

    func captureCredits(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        if name != "Grosse-Schrift" { frameCreditStrip(in: app) }
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR06-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }

    /// Keep the complete row of covers in the shot. Use the actual bottom of
    /// the first tile, so a short window scrolls only by the missing amount.
    private func frameCreditStrip(in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let bounds = window.frame
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let tabs = app.tabBars.firstMatch
        let film = app.descendants(matching: .any).matching(identifier: "yearInReview.story.credits.film.0").firstMatch
        guard let area = ShellViewportGesture.visibleArea(
            window: bounds, scroll: scroll.frame, pinnedBottom: header.frame.maxY,
            tabBar: tabs.exists ? tabs.frame : nil
        ), film.frame.maxY > area.maxY - 5 else { return }
        let travel = min(area.height * 0.60, max(32, film.frame.maxY - area.maxY + 28))
        let point = window.coordinate(withNormalizedOffset: .zero)
        let x = area.minX - bounds.minX + 12
        let y = area.midY - bounds.minY
        let start = point.withOffset(CGVector(dx: x, dy: y + travel / 2))
        let end = point.withOffset(CGVector(dx: x, dy: y - travel / 2))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }
}
#endif
