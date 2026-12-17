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
        checkLostFirstSearchCard()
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
        try checkSearchViewport()
        try checkMovieLibraryPull()
        checkLongClubRoutes()
        try checkClubViewport()
    }

    private func checkMovieLibraryPull() throws {
        let window = CGRect(x: 60, y: 20, width: 402, height: 820)
        let list = CGRect(x: 48, y: 226, width: 432, height: 600)
        let search = CGRect(x: 72, y: 718, width: 378, height: 46)
        let tabs = CGRect(x: 60, y: 770, width: 402, height: 70)
        func pull(_ row: CGRect) -> MovieLibraryPull? {
            MovieLibraryPull(window: window, container: list, row: row,
                             headerBottom: 268, overlays: [tabs, search])
        }
        let card = CGRect(x: 80, y: 226, width: 312, height: 220)
        let compact = CGRect(x: 76, y: 276, width: 300, height: 44)
        let poster = CGRect(x: 318, y: 276, width: 124, height: 200)
        for row in [card, compact, poster] {
            let path = try XCTUnwrap(pull(row))
            XCTAssertTrue(row.contains(path.start))
            XCTAssertGreaterThan(path.start.y, 268)
            XCTAssertEqual(path.start.x, path.end.x)
            XCTAssertGreaterThan(path.end.y - path.start.y, 88)
            XCTAssertLessThan(path.end.y, search.minY - 12)
            XCTAssertTrue(window.contains(path.end))
        }
        XCTAssertNil(pull(compact.offsetBy(dx: 0, dy: -100)))
        XCTAssertNil(pull(poster.offsetBy(dx: 200, dy: 0)))
        XCTAssertNil(pull(compact.offsetBy(dx: 0, dy: 420)))
        XCTAssertNil(pull(.zero))
    }

    private func checkLongClubRoutes() {
        // The FIX09 run measured 164 points of progress per slow drag.
        // Even 40 of those cannot bring this continuation button into view.
        let area = CGRect(x: 0, y: 549.33, width: 402, height: 241.67)
        let start = CGRect(x: 32, y: 8020.67, width: 323, height: 263.33)
        XCTAssertGreaterThan(start.minY - 40 * 164, area.maxY)
        var viewport = ClubScrollViewport()
        let step = viewport.next(in: area, target: start, owner: .home)
        XCTAssertTrue(step.fast)
        XCTAssertTrue(area.contains(step.start))
        XCTAssertTrue(area.contains(step.end))
        XCTAssertGreaterThan(step.start.x, start.maxX)
        XCTAssertGreaterThan(step.start.y, step.end.y)

        // On return from open responses, the goal moved far away again.
        // Recompute the decision from the new frame on each gesture.
        let club = CGRect(x: 0, y: 533, width: 402, height: 258)
        let goal = CGRect(x: 28, y: 1114, width: 256.67, height: 110)
        let moved = goal.offsetBy(dx: 0, dy: 6686.67)
        var returning = ClubScrollViewport()
        XCTAssertFalse(returning.next(in: club, target: goal, owner: .home).fast)
        XCTAssertTrue(returning.next(in: club, target: moved, owner: .home).fast)
        XCTAssertFalse(returning.next(in: club, target: .zero, owner: .home).fast)
        XCTAssertFalse(returning.next(in: club, target: moved, owner: .editor).fast)
        checkYearlyGoalApproach(in: club)
        checkDraftApproach(in: area)
    }

    private func checkDraftApproach(in area: CGRect) {
        // FIX12. The fourth resume button advanced 164 points per drag.
        // Drag 24 at x=390 returned it to the original position.
        let start = CGRect(x: 16, y: 4843.67, width: 342, height: 77.33)
        let near = start.offsetBy(dx: 0, dy: -23 * 164)
        var viewport = ClubScrollViewport()
        let first = viewport.next(in: area, target: start, owner: .drafts)
        let approach = viewport.next(in: area, target: near, owner: .drafts)
        XCTAssertTrue(first.fast)
        XCTAssertFalse(approach.fast)
        for step in [first, approach] {
            XCTAssertGreaterThan(step.start.x, start.maxX)
            XCTAssertLessThanOrEqual(step.start.x, area.maxX - 32)
        }
        let retry = viewport.next(in: area, target: start, owner: .drafts)
        let close = viewport.next(in: area, target: near, owner: .drafts)
        XCTAssertTrue(retry.fast)
        XCTAssertFalse(close.fast)
        XCTAssertLessThan(retry.start.x, start.maxX)
        XCTAssertLessThan(close.start.x, start.maxX)
        for step in [first, approach, retry, close] {
            XCTAssertTrue(area.contains(step.start) && area.contains(step.end))
            XCTAssertGreaterThan(step.start.y, step.end.y)
            XCTAssertEqual(step.start.x, step.end.x)
        }
        var fallback = ClubScrollViewport()
        let missing = fallback.next(in: area, target: .zero, owner: .drafts)
        XCTAssertFalse(missing.fast)
        XCTAssertLessThan(missing.start.x, area.maxX - 32)
        let full = CGRect(x: 16, y: near.minY, width: 370, height: 77.33)
        let tight = fallback.next(in: area, target: full, owner: .drafts)
        XCTAssertTrue(area.contains(tight.start))
        XCTAssertLessThan(tight.start.x, area.maxX - 32)
        XCTAssertFalse(viewport.next(in: area, target: start, owner: .completion).fast)
    }

    private func checkYearlyGoalApproach(in club: CGRect) {
        // FIX10, gestures 6, 21 and 37. Each drag at x=390 moved the goal
        // 6,686.67 points away. An ordinary advance must not restore that lane.
        var viewport = ClubScrollViewport()
        let goal = CGRect(x: 28, y: 982.33, width: 256.67, height: 110)
        let approach = viewport.next(in: club, target: goal, owner: .home)
        XCTAssertFalse(approach.fast)
        XCTAssertGreaterThan(approach.start.x, goal.maxX)
        XCTAssertLessThanOrEqual(approach.start.x, club.maxX - 44)
        let moved = goal.offsetBy(dx: 0, dy: 6686.67)
        let retry = viewport.next(in: club, target: moved, owner: .home)
        let advance = viewport.next(in: club, target: moved.offsetBy(dx: 0, dy: -489), owner: .home)
        let close = viewport.next(in: club, target: goal, owner: .home)
        XCTAssertTrue(retry.fast)
        XCTAssertTrue(advance.fast)
        XCTAssertFalse(close.fast)
        for step in [retry, advance, close] {
            XCTAssertTrue(club.contains(step.start))
            XCTAssertTrue(club.contains(step.end))
            XCTAssertGreaterThan(step.start.y, step.end.y)
            XCTAssertEqual(step.start.x, step.end.x)
            XCTAssertLessThan(step.start.x, goal.maxX)
        }
    }

    private func checkClubViewport() throws {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let tabs = CGRect(x: 0, y: 791, width: 402, height: 83)
        let club = try XCTUnwrap(ClubScrollViewport.area(
            window: window, scroll: window, top: 533, tabs: tabs, keyboard: nil, footer: nil
        ))
        XCTAssertEqual(club, CGRect(x: 0, y: 533, width: 402, height: 258))
        var viewport = ClubScrollViewport()
        let target = CGRect(x: 16, y: 830, width: 370, height: 44)
        let forward = viewport.next(in: club, target: target)
        let stalled = viewport.next(in: club, target: target)
        let back = viewport.next(in: club, target: target.offsetBy(dx: 0, dy: -480))
        XCTAssertNotEqual(forward.start.x, stalled.start.x)
        XCTAssertEqual(forward.start.y - forward.end.y, 185.76, accuracy: 0.01)
        XCTAssertEqual(back.end.y - back.start.y, 92.88, accuracy: 0.01)
        let lost = viewport.next(in: club, target: .zero)
        XCTAssertGreaterThan(lost.start.y, lost.end.y)
        for step in [forward, stalled, back, lost] {
            XCTAssertTrue(club.contains(step.start))
            XCTAssertTrue(club.contains(step.end))
            XCTAssertGreaterThan(step.start.x, target.maxX)
            XCTAssertFalse(step.fast)
        }

        let form = CGRect(x: 16, y: 180, width: 370, height: 690)
        let footer = CGRect(x: 32, y: 650, width: 338, height: 150)
        func area(_ keyboard: CGRect?) -> CGRect? {
            ClubScrollViewport.area(window: window, scroll: form, top: 208, tabs: nil,
                                    keyboard: keyboard, footer: footer)
        }
        XCTAssertEqual(area(nil), CGRect(x: 16, y: 208, width: 370, height: 442))
        XCTAssertEqual(area(CGRect(x: 0, y: 530, width: 402, height: 344))?.maxY, 530)
        XCTAssertNil(area(CGRect(x: 0, y: 252, width: 402, height: 622)))
        try checkDraftEditorViewport(in: window)
    }

    private func checkDraftEditorViewport(in window: CGRect) throws {
        // FIX09 measured progress at y=433. Model a two-line status above it.
        let progress = CGRect(x: 16, y: 433, width: 370, height: 78)
        let status = CGRect(x: 16, y: 337, width: 370, height: 88)
        let save = CGRect(x: 16, y: 519, width: 370, height: 100)
        let footer = ClubScrollViewport.editorFooter(status: status, progress: progress, save: save)
        let area = try XCTUnwrap(ClubScrollViewport.area(
            window: window, scroll: CGRect(x: 0, y: 183, width: 402, height: 691), top: 183,
            tabs: nil, keyboard: nil, footer: footer
        ))
        XCTAssertEqual(area.maxY, 327)
        XCTAssertEqual(ClubScrollViewport.editorFooter(status: nil, progress: progress, save: save)?.minY, 423)
        XCTAssertEqual(ClubScrollViewport.editorFooter(status: nil, progress: nil, save: save)?.minY, 509)
        let comment = CGRect(x: 24, y: 1541.33, width: 354, height: 514)
        var viewport = ClubScrollViewport()
        var starts = Set<CGFloat>()
        for _ in 0..<3 {
            let step = viewport.next(in: area, target: comment, owner: .editor)
            XCTAssertTrue(area.contains(step.start))
            XCTAssertTrue(area.contains(step.end))
            XCTAssertTrue(step.start.x < comment.minX || step.start.x > comment.maxX)
            XCTAssertGreaterThan(step.start.x, area.minX + 20)
            XCTAssertLessThan(step.start.x, comment.minX)
            XCTAssertEqual(step.start.x, step.end.x)
            XCTAssertGreaterThan(step.start.y, step.end.y)
            XCTAssertFalse(step.fast)
            starts.insert(step.start.y)
        }
        XCTAssertEqual(starts.count, 3)
        try checkTallEditorComment()
    }

    private func checkTallEditorComment() throws {
        // FIX10 measured these frames before gestures 18, 19 and 39 in both
        // large-text tests. The next drag could take the form back to its top.
        let area = CGRect(x: 0, y: 183, width: 402, height: 129 + 2.0 / 3)
        func visible(_ y: CGFloat) -> CGRect? {
            let field = CGRect(x: 24, y: y, width: 354, height: 514)
            return ClubScrollViewport.exposedEditorComment(field, in: area)
        }
        XCTAssertNil(visible(338 + 1.0 / 3))
        XCTAssertNil(visible(area.maxY - 43))
        let first = try XCTUnwrap(visible(254 + 2.0 / 3))
        XCTAssertEqual(first.height, 58, accuracy: 0.01)
        XCTAssertEqual(first.width, 354)
        let full = try XCTUnwrap(visible(171))
        XCTAssertEqual(full.height, area.height, accuracy: 0.01)
        XCTAssertNil(visible(area.minY - 514))
        let edge = CGRect(x: area.maxX - 43, y: 171, width: 354, height: 514)
        XCTAssertNil(ClubScrollViewport.exposedEditorComment(edge, in: area))
        let small = CGRect(x: 24, y: 200, width: 354, height: 112)
        XCTAssertNil(ClubScrollViewport.exposedEditorComment(small, in: area))
        checkStalledEditor(in: area)
    }

    private func checkStalledEditor(in area: CGRect) {
        // FIX11 stopped at 955.67 for the last 33 measurements. In FIX10
        // a short drag in the outer padding took the field to 898, then 840.33.
        var viewport = ClubScrollViewport()
        let stalledPositions: [CGFloat] = [955 + 2.0 / 3, 898]
        for y in stalledPositions {
            let field = CGRect(x: 24, y: y, width: 354, height: 514)
            for _ in 0..<3 {
                let step = viewport.next(in: area, target: field, owner: .editor)
                XCTAssertLessThan(step.start.x, field.minX)
            }
            let escape = viewport.next(in: area, target: field, owner: .editor)
            XCTAssertEqual(escape.start.x, area.maxX - 12)
            XCTAssertGreaterThan(escape.start.x, field.maxX)
            XCTAssertEqual(escape.start.x, escape.end.x)
            XCTAssertEqual(escape.start.y - escape.end.y, 67.43, accuracy: 0.01)
            XCTAssertTrue(area.contains(escape.start) && area.contains(escape.end))
            XCTAssertFalse(escape.fast)
        }
        let close = CGRect(x: 24, y: 254 + 2.0 / 3, width: 354, height: 514)
        for _ in 0..<4 {
            let step = viewport.next(in: area, target: close, owner: .editor)
            XCTAssertLessThan(step.start.x, close.minX)
            XCTAssertTrue(area.contains(step.start) && area.contains(step.end))
        }
    }

    private func checkSearchViewport() throws {
        // Synthetic fixed header and list, using the phone dimensions from the run.
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let list = CGRect(x: 8, y: 564, width: 386, height: 310)
        let tabs = CGRect(x: 0, y: 791, width: 402, height: 83)
        func area(_ keyboardY: CGFloat?) -> CGRect? {
            SearchResultViewport.area(
                window: window, scroll: list, pinnedBottom: 702, tabBar: tabs,
                keyboard: keyboardY.map { CGRect(x: 0, y: $0, width: 402, height: 874 - $0) }
            )
        }
        let visible = try XCTUnwrap(area(nil))
        XCTAssertEqual(visible, CGRect(x: 8, y: 702, width: 386, height: 89))
        XCTAssertFalse(visible.contains(CGPoint(x: 201, y: 628)))
        XCTAssertNil(area(746))
        XCTAssertEqual(area(747)?.height, 45)
        let title = CGRect(x: 24, y: 420, width: 354, height: 650)
        let button = CGRect(x: 24, y: 724, width: 354, height: 44)
        XCTAssertTrue(SearchResultViewport.canHit(title, in: visible))
        XCTAssertTrue(SearchResultViewport.canHit(button, in: visible))
        XCTAssertFalse(SearchResultViewport.canHit(button.offsetBy(dx: 0, dy: 28), in: visible))
        var viewport = SearchResultViewport()
        let forward = viewport.next(in: visible, target: button.offsetBy(dx: 0, dy: 190),
                                    toolbar: nil, successor: nil)
        let reverse = viewport.next(in: visible, target: button.offsetBy(dx: 0, dy: -190),
                                    toolbar: nil, successor: nil)
        XCTAssertGreaterThan(forward.start.y - forward.end.y, reverse.end.y - reverse.start.y)
        XCTAssertLessThan(reverse.start.y, reverse.end.y)
        for step in [forward, reverse] {
            XCTAssertTrue(visible.contains(step.start))
            XCTAssertTrue(visible.contains(step.end))
        }
    }

    private func checkLostFirstSearchCard() {
        let area = CGRect(x: 8, y: 590, width: 386, height: 201)
        let below = CGRect(x: 24, y: 920, width: 354, height: 64)
        var viewport = SearchResultViewport()
        for y in [0, -100] {
            let step = viewport.next(in: area, target: below.offsetBy(dx: 0, dy: CGFloat(y)),
                                     toolbar: nil, successor: nil)
            XCTAssertGreaterThan(step.start.y, step.end.y)
        }
        let missingFrames: [CGRect?] = [nil, CGRect.zero]
        for target in missingFrames {
            let back = viewport.next(in: area, target: target, toolbar: nil, successor: nil)
            XCTAssertLessThan(back.start.y, back.end.y)
            XCTAssertTrue(area.contains(back.start))
            XCTAssertTrue(area.contains(back.end))
        }
        let visible = CGRect(x: 24, y: 620, width: 354, height: 60)
        let first = viewport.next(in: area, target: nil, toolbar: visible, successor: nil)
        XCTAssertGreaterThan(first.start.y, first.end.y)
        var fresh = SearchResultViewport()
        let passed = fresh.next(in: area, target: nil, toolbar: nil, successor: visible)
        XCTAssertLessThan(passed.start.y, passed.end.y)
    }
}
