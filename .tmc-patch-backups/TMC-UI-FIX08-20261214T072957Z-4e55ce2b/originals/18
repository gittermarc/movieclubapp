import CoreGraphics
import XCTest

extension AppShellUITestCase {
    /// Keep a full button inside the exposed area before tapping near its edge.
    /// Large text may occupy more than one viewport. Measure it in place.
    @MainActor
    func revealForMeasurement(_ element: XCUIElement, scroll: XCUIElement,
                              below header: XCUIElement, in app: XCUIApplication,
                              file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(scroll.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(header.waitForExistence(timeout: 5), file: file, line: line)
        let window = app.windows.firstMatch.frame
        let viewport = scroll.frame.intersection(window)
        let top = max(header.frame.maxY, viewport.minY) + 4
        var bottom = viewport.maxY - 8
        let bar = app.tabBars.firstMatch
        if bar.exists, bar.frame.minY > window.midY {
            bottom = min(bottom, bar.frame.minY - 8)
        }
        XCTAssertGreaterThan(bottom - top, 44, file: file, line: line)
        let center = (top + bottom) / 2
        let distance = (bottom - top) * 0.22
        let origin = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
        let upper = origin.withOffset(CGVector(dx: 0, dy: center - distance - scroll.frame.minY))
        let lower = origin.withOffset(CGVector(dx: 0, dy: center + distance - scroll.frame.minY))
        for _ in 0..<40 {
            var above = false
            if element.exists, !element.frame.isEmpty {
                let frame = element.frame
                let visible = frame.minY >= top && frame.maxY <= bottom
                let tallText = element.elementType != .button && frame.height > (bottom - top) / 2
                    && frame.midY >= top && frame.midY <= bottom
                if element.isHittable && (visible || tallText) {
                    XCTAssertGreaterThanOrEqual(frame.minX, viewport.minX - 1, file: file, line: line)
                    XCTAssertLessThanOrEqual(frame.maxX, viewport.maxX + 1, file: file, line: line)
                    return
                }
                above = frame.midY < center
            }
            let start = above ? upper : lower
            start.press(forDuration: 0.1, thenDragTo: above ? lower : upper,
                        withVelocity: .fast, thenHoldForDuration: 0.15)
        }
        XCTFail("Das Element ist im sichtbaren Bereich nicht bedienbar. \(element)", file: file, line: line)
    }
}
