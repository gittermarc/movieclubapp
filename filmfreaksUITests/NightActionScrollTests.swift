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
        checkNarrowMovieNight()
        checkEditFormStall()
    }

    private func checkEditFormStall() {
        // FIX03 moved the action once, then reported the same frame through
        // the next 39 attempts at three different points inside the form.
        let area = CGRect(x: 0, y: 402 + 2.0 / 3.0, width: 402, height: 310 + 1.0 / 3.0)
        let initial = CGRect(x: 26.167, y: 2039, width: 350.333, height: 96.667)
        let stuck = initial.offsetBy(dx: 0, dy: -232 - 1.0 / 3.0)
        var gesture = MovieNightFormGesture()
        var motion = NightActionScroll(onClub: false)
        var steps: [NightActionScroll.Step] = []
        for frame in [initial, stuck, stuck, stuck, stuck.offsetBy(dx: 0, dy: -100), initial.offsetBy(dx: 0, dy: -1800)] {
            let raw = motion.next(offset: frame.midY - area.midY, height: area.height, width: area.width)
            let step = gesture.adjust(raw, in: area, target: frame)
            let x = area.minX + step.x
            XCTAssertGreaterThan(x, area.maxX - 16)
            XCTAssertTrue(area.contains(CGPoint(x: x, y: area.midY + step.travel / 2)))
            XCTAssertTrue(area.contains(CGPoint(x: x, y: area.midY - step.travel / 2)))
            XCTAssertFalse(step.fast)
            steps.append(step)
        }
        XCTAssertEqual(steps[0].x, 390)
        XCTAssertEqual(steps[1].travel, 242.06, accuracy: 0.01)
        XCTAssertEqual(steps[2].x, 394)
        XCTAssertLessThan(steps[2].travel, steps[1].travel)
        XCTAssertEqual(steps[3].x, 388)
        XCTAssertEqual(steps[4].x, 390)
        XCTAssertLessThan(steps[5].travel, 0)
        XCTAssertLessThan(abs(steps[5].travel), steps[4].travel)
    }

    private func checkNarrowMovieNight() {
        // FIX02 reported this range for both the dashboard and the form.
        // The bottom inset below is synthetic, independent of the simulator.
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let tabs = CGRect(x: 0, y: 791, width: 402, height: 83)
        let top: CGFloat = 490 + 2.0 / 3.0
        let form = CGRect(x: 0, y: 470, width: 402, height: 404)
        let save = CGRect(x: 16, y: 707, width: 370, height: 76)
        guard let club = MovieNightViewport.area(window: window, scroll: window, top: top,
                                                tabs: tabs, save: nil),
              let editor = MovieNightViewport.area(window: window, scroll: form, top: top,
                                                  tabs: tabs, save: save) else {
            XCTFail("Sichtbare Bereiche für Club und Bearbeiten fehlen.")
            return
        }
        XCTAssertEqual(club.minY, 494 + 2.0 / 3.0, accuracy: 0.01)
        XCTAssertEqual(club.maxY, 783, accuracy: 0.01)
        XCTAssertEqual(editor.maxY, 699, accuracy: 0.01)
        XCTAssertFalse(editor.intersects(save))
        XCTAssertNil(MovieNightViewport.area(window: window, scroll: form, top: 651, tabs: tabs, save: save))
        var drag = NightActionScroll(onClub: true)
        let first = drag.next(offset: 300, height: club.height, width: club.width)
        let back = drag.next(offset: -300, height: club.height, width: club.width)
        XCTAssertEqual(first.travel, 126.87, accuracy: 0.01)
        XCTAssertEqual(back.travel, -63.43, accuracy: 0.01)
        XCTAssertTrue(club.contains(CGPoint(x: back.x, y: club.midY + back.travel / 2)))
        XCTAssertTrue(club.contains(CGPoint(x: back.x, y: club.midY - back.travel / 2)))
    }
}
