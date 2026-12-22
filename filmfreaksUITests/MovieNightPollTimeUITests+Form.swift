import CoreGraphics
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func openDateForm(in app: XCUIApplication) {
        let open = app.buttons["movieNight.polls.create"]
        reveal(open, in: app)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        XCTAssertTrue(app.scrollViews["movieNight.poll.create.form"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["movieNight.poll.create.save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].isEnabled)
        XCTAssertFalse(app.descendants(matching: .any)["movieNight.poll.create.time-zone"].exists)
        XCTAssertFalse(app.staticTexts["Planungszeitzone"].exists)
        for field in app.textFields.allElementsBoundByIndex {
            XCTAssertFalse(field.placeholderValue?.contains("Europe/Berlin") == true)
        }
    }

    @discardableResult
    func enterField(_ id: String, text: String, in app: XCUIApplication) -> XCUIElement {
        let single = app.textFields[id]
        let field = id == "movieNight.poll.create.title" && !single.exists ? app.textViews[id] : single
        exposeInput(field, in: app)
        field.tap()
        field.typeText(text)
        XCTAssertEqual(field.value as? String, text)
        return field
    }

    func chooseOccurrence(_ choice: String, row: Int, offset: String, in app: XCUIApplication) {
        let button = app.buttons["movieNight.poll.option.\(row).occurrence.\(choice)"]
        exposeInput(button, in: app)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.label.contains(offset))
        button.tap()
        XCTAssertTrue(button.wait(for: \.isSelected, toEqual: true, timeout: 5))
    }

    /// The interactive keyboard can move the pinned action during a drag.
    /// Recalculate the visible area and use the existing margin gesture.
    func exposeInput(_ input: XCUIElement, in app: XCUIApplication, forward: Bool = true) {
        let window = app.windows.firstMatch
        let scroll = app.scrollViews["movieNight.poll.create.form"]
        let save = app.buttons["movieNight.poll.create.save"]
        let bar = app.navigationBars.firstMatch
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let sections = app.descendants(matching: .any).matching(identifier: "movieNight.planning.section").firstMatch
        let tabs = app.tabBars.firstMatch
        var motion = NightActionScroll(onClub: false)
        var gesture = MovieNightFormGesture()
        for attempt in 0..<41 {
            let bounds = window.frame
            var top = bounds.minY
            for pinned in [header, bar, sections] where pinned.exists {
                top = max(top, pinned.frame.maxY)
            }
            guard scroll.exists, save.exists,
                  let area = MovieNightViewport.area(window: bounds, scroll: scroll.frame, top: top,
                      tabs: tabs.exists ? tabs.frame : nil, save: save.frame) else { break }
            let target = input.exists ? input.frame : .zero
            if !target.isEmpty, area.contains(CGPoint(x: target.midX, y: target.midY)), input.isHittable {
                return
            }
            guard attempt < 40 else { break }
            let offset = target.isEmpty ? (forward ? area.height : -area.height) : target.midY - area.midY
            let raw = motion.next(offset: offset, height: area.height, width: area.width)
            let step = gesture.adjust(raw, in: area, target: target)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let x = area.minX - bounds.minX + step.x
            let y = area.midY - bounds.minY
            let start = origin.withOffset(CGVector(dx: x, dy: y + step.travel / 2))
            let end = origin.withOffset(CGVector(dx: x, dy: y - step.travel / 2))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        }
        XCTFail("Eingabe zwischen Kopfbereich und Speichern nicht erreichbar. \(input)")
    }
}
