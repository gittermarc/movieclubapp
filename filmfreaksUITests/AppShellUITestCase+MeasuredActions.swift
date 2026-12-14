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
        // Group cards have at least 16 pt of outer padding. A drag through their
        // center can begin on a full-width group switch or a destructive menu.
        let isGroupSheet = scroll.identifier == "groups.scroll"
        let x = isGroupSheet ? viewport.maxX - 14 : viewport.midX
        let origin = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
        let upper = origin.withOffset(CGVector(dx: x - window.minX, dy: center - distance - window.minY))
        let lower = origin.withOffset(CGVector(dx: x - window.minX, dy: center + distance - window.minY))
        for _ in 0..<40 {
            guard scroll.exists, header.exists else {
                XCTFail("Ansicht vor Erreichen des Messziels geschlossen. \(element)", file: file, line: line)
                return
            }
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
