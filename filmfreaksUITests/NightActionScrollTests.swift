import CoreGraphics
import XCTest

/// Geometry only. The acceptance journey separately checks the actual hit target.
final class NightActionScrollTests: XCTestCase {
    func testDetailGesturesStayInsideAndReachTheRecordedRatingFrameInTheModel() {
        let top: CGFloat = 338.3333333333
        let bottom: CGFloat = 783
        let height = bottom - top
        let center = top + height / 2
        let widths: [CGFloat] = [280, 320, 402, 768, 1024]
        for width in widths {
            var scroll = NightActionScroll(onClub: false)
            var buttonTop: CGFloat = 1608.6666666667
            for _ in 0..<3 {
                let step = scroll.next(offset: buttonTop + 29 - center, height: height, width: width)
                XCTAssertGreaterThan(step.x, 0.3 * width)
                XCTAssertLessThan(step.x, 0.7 * width)
                XCTAssertGreaterThan(step.travel, 0)
                XCTAssertLessThan(center + step.travel / 2, bottom)
                XCTAssertGreaterThan(center - step.travel / 2, top)
                // FIX09 ordinary motion was about 10.3 pt shorter than the drag.
                buttonTop -= step.travel - 10.3
            }
            XCTAssertGreaterThanOrEqual(buttonTop, top)
            XCTAssertLessThanOrEqual(buttonTop + 58, bottom)
        }
    }

    func testReversalAndStallChangeTheNextGestureWithoutChangingClubTravel() {
        var detail = NightActionScroll(onClub: false)
        let first = detail.next(offset: 340, height: 440, width: 402)
        let reset = detail.next(offset: 1061, height: 440, width: 402)
        let reversed = detail.next(offset: -260, height: 440, width: 402)
        XCTAssertNotEqual(first.x, reset.x)
        XCTAssertLessThan(reset.x, 0.7 * 402)
        XCTAssertLessThan(reversed.travel, 0)
        XCTAssertLessThan(abs(reversed.travel), reset.travel)
        XCTAssertFalse(reversed.fast)
        var club = NightActionScroll(onClub: true)
        let card = club.next(offset: 250, height: 440, width: 402)
        XCTAssertEqual(card.x, 390)
        XCTAssertEqual(card.travel, 193.6, accuracy: 0.01)
        XCTAssertFalse(card.fast)
    }
}
