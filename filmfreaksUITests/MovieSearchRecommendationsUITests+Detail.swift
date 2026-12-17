import CoreGraphics
import XCTest

extension MovieSearchRecommendationsUITests {
    @MainActor
    func openMore(_ id: Int, in app: XCUIApplication) {
        let shelf = clubShelf(in: app)
        let menu = shelf.buttons["discover.movie.\(id).menu"]
        if id == 951002 {
            showSecondMenuIfNeeded(menu, in: app)
        }
        show(menu, name: "Menü-\(id)", in: app)
        menu.tap()
        let predicate = NSPredicate(format: "identifier == %@ OR label == %@",
                                    "discover.club.\(id).more", "Mehr wie dieser Film")
        let action = app.buttons.matching(predicate).firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        XCTAssertTrue(action.wait(for: \.isHittable, toEqual: true, timeout: 5))
        action.tap()
        XCTAssertTrue(app.scrollViews["search.detail.scroll"].waitForExistence(timeout: 5),
                      searchDetailFailure(in: app))
    }

    @MainActor
    func closeMore(in app: XCUIApplication) {
        let close = app.buttons["search.detail.recommendations.close"]
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 5))
        close.tap()
        XCTAssertTrue(app.scrollViews["search.detail.scroll"].waitForNonExistence(timeout: 5))
    }

    /// This assertion deliberately does not scroll. The destination itself
    /// must position the requested content after receiving its local response.
    @MainActor
    func assertRevealedByDetail(_ target: XCUIElement, in app: XCUIApplication,
                                file: StaticString = #filePath, line: UInt = #line) {
        let scroll = app.scrollViews["search.detail.scroll"]
        guard target.waitForExistence(timeout: 5),
              target.wait(for: \.isHittable, toEqual: true, timeout: 5) else {
            let evidence = searchDetailFailure(in: app)
            XCTFail("Das Detail zeigt sein Ziel nicht selbstständig an. \(evidence)", file: file, line: line)
            return
        }
        let visible = scroll.frame.intersection(app.windows.firstMatch.frame)
        let point = CGPoint(x: target.frame.midX, y: target.frame.midY)
        XCTAssertTrue(visible.contains(point), file: file, line: line)
    }

    /// A compact phone can clip the trailing menu of the second card.
    /// Drag only inside the actual row, clear of the sticky header and tabs.
    @MainActor
    private func showSecondMenuIfNeeded(_ menu: XCUIElement, in app: XCUIApplication) {
        let shelf = clubShelf(in: app)
        let first = shelf.buttons["discover.movie.951001.menu"]
        show(first, name: "Erstes-Menü", in: app)
        let window = app.windows.firstMatch
        let bounds = window.frame
        let area = bounds.intersection(shelf.frame)
        if menu.exists, !menu.frame.isEmpty,
           menu.frame.minX >= area.minX, menu.frame.maxX <= area.maxX { return }
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let y = first.frame.midY - bounds.minY
        let start = origin.withOffset(CGVector(dx: area.maxX - bounds.minX - 24, dy: y))
        let end = origin.withOffset(CGVector(dx: area.midX - bounds.minX, dy: y))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
    }
}
