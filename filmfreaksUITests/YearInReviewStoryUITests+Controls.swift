#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

protocol YearInReviewStoryUIFlow: YearInReviewUIFlow {}

@MainActor
extension YearInReviewStoryUIFlow where Self: AppShellUITestCase {
    func enterFromClub(largeText: Bool = false, posters: Bool = false) -> XCUIApplication {
        let size = largeText ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : []
        let images = posters ? ["-shell-ui-year-posters"] : []
        let app = launchShell(arguments: ["-shell-ui-year-in-review"] + size + images)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        let scroll = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        let entry = app.buttons["shell.club.yearInReview"]
        revealInViewport(entry, name: "Rückblick im Club", scroll: scroll, in: app, attempts: 40)
        XCTAssertTrue(entry.wait(for: \.isEnabled, toEqual: true, timeout: 8))
        entry.tap()
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        return app
    }

    func openingID(in app: XCUIApplication) throws -> UUID {
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        let value = try XCTUnwrap(app.staticTexts["shell.fixture.statsPathCount"].value as? String)
        return try XCTUnwrap(UUID(uuidString: value))
    }

    func reportAction(_ action: String, in app: XCUIApplication) -> XCUIElement {
        let button = control(action, scroll: "yearInReview.scroll", in: app)
        XCTAssertTrue(button.label.contains(action == "start" ? "Film ab!" : "Alle Zahlen"))
        return button
    }

    func storyButton(_ action: String, in app: XCUIApplication) -> XCUIElement {
        control(action, scroll: "yearInReview.story.scroll", in: app)
    }

    func tapStory(_ action: String, in app: XCUIApplication) {
        storyButton(action, in: app).tap()
    }

    private func control(_ action: String, scroll: String, in app: XCUIApplication) -> XCUIElement {
        let container = app.scrollViews[scroll]
        XCTAssertTrue(container.waitForExistence(timeout: 8))
        let matches = app.buttons.matching(identifier: "yearInReview.story.\(action)")
        let button = matches.firstMatch
        if scroll == "yearInReview.scroll" {
            // At the largest text size the perspective controls span all three
            // usual drag lanes. Use the same clear margin as the card entry.
            let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
            viewportLog(action, scroll: container, inset: nil, in: app)
            revealForMeasurement(button, scroll: container, below: header, in: app,
                                 attempts: 40, centerWrappedStats: true)
        } else {
            revealInViewport(button, name: action, scroll: container, in: app, attempts: 40)
        }
        XCTAssertEqual(matches.count, 1)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertGreaterThanOrEqual(button.frame.width, 44)
        XCTAssertTrue(button.isEnabled && button.isHittable)
        return button
    }

    @discardableResult
    func scene(_ id: String, year: String = "2026", contains expected: String, in app: XCUIApplication) -> XCUIElement {
        let scroll = app.scrollViews["yearInReview.story.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        let matches = app.descendants(matching: .any).matching(identifier: "yearInReview.story.\(id)")
        let content = matches.firstMatch
        XCTAssertTrue(content.waitForExistence(timeout: 8))
        let updated = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", year, expected),
            object: content
        )
        XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 8), .completed, content.label)
        revealInViewport(content, name: id, scroll: scroll, in: app, attempts: 40)
        XCTAssertEqual(matches.count, 1)
        XCTAssertFalse(app.scrollViews["yearInReview.scroll"].exists)
        XCTAssertFalse(app.buttons["yearInReview.card.open"].exists)
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        return content
    }

    /// Begin on the actual stage, well inside the system's back-swipe edge.
    func swipe(_ stage: XCUIElement, forward: Bool, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let navigation = app.navigationBars.firstMatch
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let tabs = app.tabBars.firstMatch
        let top = max(navigation.exists ? navigation.frame.maxY : 0, header.exists ? header.frame.maxY : 0)
        guard let area = ShellViewportGesture.visibleArea(
            window: window.frame, scroll: app.scrollViews["yearInReview.story.scroll"].frame,
            pinnedBottom: top, tabBar: tabs.exists ? tabs.frame : nil
        ) else {
            XCTFail("Keine freie Wischfläche.")
            return
        }
        let surface = stage.frame.intersection(area)
        XCTAssertGreaterThan(surface.width, 160)
        XCTAssertGreaterThan(surface.height, 44)
        let center = window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: surface.midX - window.frame.minX, dy: surface.midY - window.frame.minY)
        )
        let distance = surface.width * (forward ? 0.30 : -0.30)
        let start = center.withOffset(CGVector(dx: distance, dy: 0))
        let end = center.withOffset(CGVector(dx: -distance, dy: 0))
        start.press(forDuration: 0, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0)
    }

    func assertNoStory(in app: XCUIApplication) {
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        XCTAssertFalse(app.buttons["yearInReview.story.start"].exists)
        XCTAssertFalse(app.buttons["yearInReview.card.open"].exists)
    }

    /// Do not scroll from the test. The requested button must expose the count on its own.
    func assertNumbers(_ id: String, count: String, in app: XCUIApplication) {
        let identifier = "yearInReview.\(id)"
        waitLabel(identifier, equals: count, in: app)
        XCTAssertTrue(app.staticTexts[identifier].wait(for: \.isHittable, toEqual: true, timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
    }

    func capture(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR02-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
