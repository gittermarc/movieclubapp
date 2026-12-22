#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension YearInReviewFilmCalendarUITests {
    /// Compare the combined artwork, whose width is independent of the
    /// individual film titles and the current vertical scroll position.
    func calendarColumn(in app: XCUIApplication) -> CGRect {
        let viewport = app.scrollViews["yearInReview.story.scroll"].frame
        let stage = app.descendants(matching: .any).matching(identifier: "yearInReview.story.calendar").firstMatch
        let frame = stage.frame
        XCTAssertEqual(viewport.width, 320, accuracy: 1)
        XCTAssertEqual(frame.minX, viewport.minX + 16, accuracy: 1)
        XCTAssertEqual(frame.maxX, viewport.maxX - 16, accuracy: 1)
        let film = app.staticTexts["yearInReview.story.calendar.film.0"].frame
        XCTAssertGreaterThan(film.width, 0)
        XCTAssertGreaterThanOrEqual(film.minX, frame.minX - 1)
        XCTAssertLessThanOrEqual(film.maxX, frame.maxX + 1)
        return frame
    }

    func compareCalendarColumn(with reference: CGRect, month: String, in app: XCUIApplication) {
        let current = calendarColumn(in: app)
        XCTAssertEqual(current.minX, reference.minX, accuracy: 1, month)
        XCTAssertEqual(current.maxX, reference.maxX, accuracy: 1, month)
    }

    func captureCalendarWidth(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR08-FIX01-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
