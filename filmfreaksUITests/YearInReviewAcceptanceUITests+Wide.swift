#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceUITests {
    func checkWideIndex(nextTo stage: XCUIElement, selected: String, in app: XCUIApplication) {
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        XCTAssertGreaterThanOrEqual(scroll.frame.width, 720)
        XCTAssertFalse(app.buttons["yearInReview.story.chapters"].exists)
        let prefix = "yearInReview.story.chapter."
        let links = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        let chapters = [("opening", "Vorspann"), ("calendar", "Filmkalender"), ("quiz", "Geteilte Meinungen"),
                        ("genres", "Unsere Filmwelt"), ("award", "Auszeichnung"), ("finale", "Jahreskarte")]
        XCTAssertEqual(links.count, chapters.count)
        let bounds = stage.frame
        XCTAssertGreaterThan(bounds.width, 0)
        var previous: CGRect?
        for (index, chapter) in chapters.enumerated() {
            let link = links.matching(identifier: prefix + chapter.0).firstMatch
            XCTAssertTrue(link.waitForExistence(timeout: 8))
            XCTAssertEqual(link.label, "Kapitel \(index + 1), \(chapter.1)")
            XCTAssertEqual(link.isSelected, chapter.0 == selected)
            let frame = link.frame
            XCTAssertGreaterThanOrEqual(frame.width, 44)
            XCTAssertGreaterThanOrEqual(frame.height, 44)
            XCTAssertGreaterThanOrEqual(frame.minX, bounds.maxX)
            XCTAssertLessThanOrEqual(frame.maxX, scroll.frame.maxX + 1)
            if let previous { XCTAssertGreaterThanOrEqual(frame.minY, previous.maxY) }
            previous = frame
        }
    }

    func verifyCalendarAcrossWidths(_ opening: UUID, in app: XCUIApplication) throws {
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        checkAugust(in: app)
        fixtureAction("year.narrow", in: app)
        waitLabel("shell.fixture.width", equals: "320", in: app)
        checkAugust(in: app)
        XCTAssertEqual(scroll.frame.width, 320, accuracy: 1)
        XCTAssertFalse(app.buttons["yearInReview.story.chapter.calendar"].exists)
        tapStory("chapters", in: app)
        let selected = storyButton("chapter.calendar", in: app)
        XCTAssertTrue(selected.isSelected)
        tapStory("backToScene", in: app)
        checkAugust(in: app)
        fixtureAction("year.wide", in: app)
        waitLabel("shell.fixture.width", equals: "window", in: app)
        checkAugust(in: app)
        checkWideIndex(nextTo: item("calendar", in: app), selected: "calendar", in: app)
        tapStory("chapter.quiz", in: app)
        progress(3, in: app)
        question(in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
    }

    private func checkAugust(in app: XCUIApplication) {
        progress(2, in: app)
        checkMonth("August", number: 8, days: ["3. August · Licht"], lead: "Filmmonat", in: app)
    }
}
#endif
