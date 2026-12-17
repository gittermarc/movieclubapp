import CoreGraphics
import XCTest

extension AcceptanceJourneyUITestCase {
    /// Recompute the area exposed between the context header and the tab
    /// bar after each gesture. The calendar sheet has its own bounds.
    @MainActor
    func positionNightAction(_ button: XCUIElement, in app: XCUIApplication,
                             scroll: XCUIElement, onClub: Bool = false,
                             openingCompletion: Bool = false,
                             file: StaticString = #filePath, line: UInt = #line) {
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let window = app.windows.firstMatch
        let bar = app.navigationBars[onClub ? "Club" : "Filmabend"]
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 5), file: file, line: line)
        if onClub { XCTAssertTrue(header.waitForExistence(timeout: 5), file: file, line: line) }
        var drag = NightActionScroll(onClub: onClub)
        var openingGesture = MovieNightFormGesture()
        let maximumGestures = 40
        for attempt in 0..<(maximumGestures + 1) {
            guard scroll.exists, bar.exists, !onClub || header.exists else {
                XCTFail("Die Ansicht für die Filmabendaktion wurde geschlossen.", file: file, line: line)
                return
            }
            let bounds = window.frame
            let viewport = scroll.frame.intersection(bounds)
            var top = max(viewport.minY, bar.frame.maxY)
            var bottom = viewport.maxY
            if onClub || !app.sheets.firstMatch.exists {
                if header.exists { top = max(top, header.frame.maxY) }
                if tabs.exists, tabs.frame.minY > bounds.midY { bottom = min(bottom, tabs.frame.minY) }
            }
            top += 4
            bottom -= 8
            let height = bottom - top
            guard !viewport.isEmpty, height > 44 else {
                XCTFail("Kein Platz für die Filmabendaktion zwischen \(top) und \(bottom).", file: file, line: line)
                return
            }
            let frame = button.exists ? button.frame : .zero
            let center = (top + bottom) / 2
            if !frame.isEmpty, frame.minY >= top, frame.maxY <= bottom, button.isHittable {
                XCTAssertGreaterThanOrEqual(frame.minX, viewport.minX - 1, file: file, line: line)
                XCTAssertLessThanOrEqual(frame.maxX, viewport.maxX + 1, file: file, line: line)
                print("TMC-Filmabend · \(button.identifier) bedienbar nach \(attempt) Gesten · Rahmen \(frame)")
                return
            }
            guard attempt < maximumGestures else {
                XCTFail("Filmabendaktion \(button) nicht bedienbar. Rahmen \(frame), sichtbar \(top) bis \(bottom).",
                        file: file, line: line)
                return
            }
            let offset = frame.isEmpty ? height : frame.midY - center
            let raw = drag.next(offset: offset, height: height, width: viewport.width)
            // Before completion the calendar detail contains interactive rows.
            // Use the exposed margin only here. The subsequent rating entry
            // still uses the interior lanes verified by the acceptance journey.
            let area = CGRect(x: viewport.minX, y: top, width: viewport.width, height: height)
            let step = openingCompletion ? openingGesture.adjust(raw, in: area, target: frame) : raw
            let half = step.travel / 2
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let x = viewport.minX - bounds.minX + step.x
            let y = center - bounds.minY
            let start = origin.withOffset(CGVector(dx: x, dy: y + half))
            let end = origin.withOffset(CGVector(dx: x, dy: y - half))
            print("TMC-Filmabend · Rahmen \(frame) · sichtbar \(top) bis \(bottom) · x \(x) · Weg \(step.travel)")
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: step.fast ? .fast : .slow,
                        thenHoldForDuration: 0.30)
        }
    }

    /// Confirmation and save are pinned to bottom insets. Scrolling the
    /// content behind those bars cannot move the buttons into view.
    @MainActor
    func assertPinnedAction(_ button: XCUIElement, in app: XCUIApplication,
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: 5), file: file, line: line)
        let frame = button.frame
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1).contains(frame), file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 44, file: file, line: line)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, !keyboard.frame.isEmpty {
            XCTAssertFalse(frame.insetBy(dx: 1, dy: 1).intersects(keyboard.frame), file: file, line: line)
        }
    }
}
