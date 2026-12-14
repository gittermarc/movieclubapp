import CoreGraphics
import XCTest

/// Synthetic frames. The original calendar log recorded only the signed gap.
final class ShellViewportGestureTests: XCTestCase {
    func testCalendarRejectsOverlapAndExactlyFortyFourPoints() throws {
        let window = CGRect(x: 0, y: 0, width: 874, height: 402)
        let list = CGRect(x: 57, y: 180, width: 760, height: 222)
        let tabs = CGRect(x: 0, y: 350, width: 874, height: 52)
        func area(_ top: CGFloat) -> CGRect? {
            ShellViewportGesture.visibleArea(window: window, scroll: list,
                                             pinnedBottom: top, tabBar: tabs)
        }
        XCTAssertNil(area(370 + 2.0 / 3.0))
        XCTAssertNil(area(306))
        let short = try XCTUnwrap(area(305))
        XCTAssertEqual(short, CGRect(x: 57, y: 305, width: 760, height: 45))
        var gesture = ShellViewportGesture()
        for y in [500, 140, 500] {
            let event = CGRect(x: 80, y: CGFloat(y), width: 700, height: 56)
            let step = gesture.next(in: short, target: event, passedTarget: false)
            XCTAssertTrue(short.contains(step.start))
            XCTAssertTrue(short.contains(step.end))
            XCTAssertGreaterThanOrEqual(abs(step.start.y - step.end.y), 24)
        }
    }

    func testLazyRowsUseOverlappingPagesAndReverseAtSuccessor() {
        let area = CGRect(x: 0, y: 252, width: 402, height: 539)
        var gesture = ShellViewportGesture()
        var columns = Set<CGFloat>()
        for _ in 0..<12 {
            let step = gesture.next(in: area, target: nil, passedTarget: false)
            XCTAssertEqual(step.start.y - step.end.y, 388.08, accuracy: 0.01)
            XCTAssertTrue(area.contains(step.start))
            XCTAssertTrue(area.contains(step.end))
            columns.insert(step.start.x)
        }
        XCTAssertEqual(columns.count, 3)
        let back = gesture.next(in: area, target: .zero, passedTarget: true)
        XCTAssertLessThan(back.start.y, back.end.y)
        XCTAssertFalse(back.fast)
    }

    func testOffsetWindowClipsListAndReversalShortensDrag() throws {
        let window = CGRect(x: 75, y: 20, width: 320, height: 402)
        let list = CGRect(x: 0, y: 0, width: 500, height: 500)
        let area = try XCTUnwrap(ShellViewportGesture.visibleArea(
            window: window, scroll: list, pinnedBottom: 222, tabBar: nil
        ))
        XCTAssertEqual(area, CGRect(x: 75, y: 222, width: 320, height: 200))
        var gesture = ShellViewportGesture()
        let bottom = CGRect(x: 100, y: 510, width: 220, height: 50)
        let first = gesture.next(in: area, target: bottom, passedTarget: false)
        let stalled = gesture.next(in: area, target: bottom, passedTarget: false)
        XCTAssertNotEqual(first.start.x, stalled.start.x)
        XCTAssertEqual(first.start.y - first.end.y, 144, accuracy: 0.01)
        let top = bottom.offsetBy(dx: 0, dy: -400)
        let back = gesture.next(in: area, target: top, passedTarget: false)
        XCTAssertEqual(back.end.y - back.start.y, 72, accuracy: 0.01)
        XCTAssertTrue(area.contains(back.start))
        XCTAssertTrue(area.contains(back.end))
    }
}
