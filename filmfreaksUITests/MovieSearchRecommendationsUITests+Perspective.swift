import CoreGraphics
import XCTest

extension MovieSearchRecommendationsUITests {
    @MainActor
    func verifyLeadingCard(_ id: Int, title: String, reason: String, in app: XCUIApplication) {
        let shelf = clubShelf(in: app)
        let text = shelf.staticTexts["discover.club.\(id).reason"]
        show(text, name: "Quellen-\(id)", in: app)
        XCTAssertEqual(text.label, reason)
        let detail = shelf.buttons["discover.movie.\(id).details"]
        XCTAssertTrue(detail.label.contains(title))
        let visible = shelf.frame.intersection(app.windows.firstMatch.frame)
        XCTAssertGreaterThanOrEqual(detail.frame.minX, visible.minX - 1)
        XCTAssertLessThan(detail.frame.minX - visible.minX, 44)
    }

    @MainActor
    func movePopularRow(in app: XCUIApplication) {
        let popular = app.scrollViews["discover.shelf.popular"]
        let first = popular.buttons["discover.movie.953001.details"]
        let second = popular.buttons["discover.movie.953002.details"]
        show(first, name: "Beliebt-Anfang", in: app)
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        // Advance one measured card, with a small allowance for the drag
        // threshold and the row's leading inset. Never write the model.
        let window = app.windows.firstMatch
        let bounds = window.frame
        let area = popular.frame.intersection(bounds)
        let spacing = second.frame.midX - first.frame.midX
        XCTAssertGreaterThan(spacing, 44)
        let half = min(area.width - 48, spacing + 26) / 2
        let center = window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: area.midX - bounds.minX, dy: first.frame.midY - bounds.minY))
        let start = center.withOffset(CGVector(dx: half, dy: 0))
        let end = center.withOffset(CGVector(dx: -half, dy: 0))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        verifyPopularPosition(in: app)
    }

    @MainActor
    func verifyPopularPosition(in app: XCUIApplication) {
        let popular = app.scrollViews["discover.shelf.popular"]
        let second = popular.buttons["discover.movie.953002.details"]
        show(second, name: "Beliebt-Zweite-Karte", in: app)
        let visible = popular.frame.intersection(app.windows.firstMatch.frame)
        XCTAssertLessThan(second.frame.midX - visible.minX, second.frame.width)
        waitProbe("popularAnchor", "953002", in: app)
    }

    @MainActor
    func verifyIndependentSearch(in app: XCUIApplication) {
        // Discovery is available only while the search field is idle.
        XCTAssertTrue(app.textFields["discover.search.field"].exists)
        XCTAssertFalse(app.buttons["discover.search.clear"].exists)
        waitProbe("queryEmpty", "1", in: app)
        waitProbe("popularAnchor", "953002", in: app)
        waitProbe("popularSubscriptions", "1", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
    }
}
