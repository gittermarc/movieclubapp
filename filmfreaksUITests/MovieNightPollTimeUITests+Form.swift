import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func openDateForm(in app: XCUIApplication) {
        let open = app.buttons["movieNight.polls.create"]
        let list = app.scrollViews["movieNight.polls.list"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        let inset = app.descendants(matching: .any).matching(identifier: "movieNight.planning.section").firstMatch
        revealByScrolling(open, in: app, attempts: 40, scroll: list, inset: inset)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        XCTAssertTrue(app.scrollViews["movieNight.poll.create.form"].waitForExistence(timeout: 5))
        let review = app.buttons["movieNight.poll.create.review"]
        XCTAssertTrue(review.waitForExistence(timeout: 5))
        XCTAssertFalse(review.isEnabled)
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].exists)
        XCTAssertFalse(pollElement("invitation.edit", in: app).exists)
        XCTAssertTrue(app.staticTexts["Wann habt ihr Zeit?"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        assertMonth("Oktober 2030", in: app)
        assertCount(0, in: app)
        XCTAssertTrue(app.buttons["movieNight.poll.shared.2000"].isSelected)
        XCTAssertFalse(app.descendants(matching: .any)["movieNight.poll.create.time-zone"].exists)
        XCTAssertFalse(app.staticTexts["Planungszeitzone"].exists)
        for field in app.textFields.allElementsBoundByIndex {
            XCTAssertFalse(field.placeholderValue?.contains("Europe/Berlin") == true)
        }
    }

    func assertCount(_ count: Int, in app: XCUIApplication) {
        let value = pollElement("selection.count", in: app)
        XCTAssertTrue(value.waitForExistence(timeout: 5))
        XCTAssertEqual(value.label, "\(count) von 12 Terminen")
        let edits = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "movieNight.poll.selection.edit."))
        XCTAssertEqual(edits.count, count)
    }

    func assertMonth(_ text: String, in app: XCUIApplication) {
        let month = pollElement("calendar.month", in: app)
        XCTAssertTrue(month.wait(for: \.label, toEqual: text, timeout: 5))
    }

    func nextMonths(_ months: [String], in app: XCUIApplication) {
        for month in months {
            tapForm("calendar.next", in: app)
            assertMonth(month, in: app)
        }
    }

    @discardableResult
    func assertSelection(_ key: String, contains text: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons["movieNight.poll.selection.edit.\(key)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.label.contains(text), button.label)
        return button
    }
}

@MainActor
extension AcceptanceJourneyUITestCase {
    func pollElement(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "movieNight.poll.\(id)").firstMatch
    }

    @discardableResult
    func tapForm(_ suffix: String, in app: XCUIApplication, forward: Bool = true) -> XCUIElement {
        let button = app.buttons["movieNight.poll.\(suffix)"]
        exposeInput(button, in: app, forward: forward)
        XCTAssertTrue(button.isEnabled)
        XCTAssertGreaterThanOrEqual(button.frame.width, 44)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
        return button
    }

    func keepPollScreen(_ title: String, in app: XCUIApplication) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = title
        capture.lifetime = .keepAlways
        add(capture)
    }

    /// Use the pinned action of the currently displayed page. Drag on the visible
    /// scroll view, away from the month controls and the bottom action.
    func exposeInput(_ input: XCUIElement, in app: XCUIApplication, forward: Bool = true) {
        let window = app.windows.firstMatch
        let preview = app.scrollViews["movieNight.poll.review.form"]
        let reviewing = preview.exists
        let answers = app.buttons["movieNight.poll.saveAnswers"]
        let voting = answers.exists
        let finalization = app.scrollViews["movieNight.poll.finalize"]
        let scroll: XCUIElement
        let save: XCUIElement
        if finalization.exists {
            scroll = finalization
            let submit = app.buttons["movieNight.poll.finalize.submit"]
            save = submit.exists ? submit : app.buttons["movieNight.poll.finalize.confirm"]
        } else if voting {
            scroll = app.scrollViews["movieNight.poll.detail"]
            save = answers
        } else {
            scroll = reviewing ? preview : app.scrollViews["movieNight.poll.create.form"]
            save = app.buttons[reviewing ? "movieNight.poll.create.save" : "movieNight.poll.create.review"]
        }
        let progress = app.staticTexts["movieNight.poll.progress"]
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
            guard scroll.exists, save.exists else { break }
            let footer = voting && progress.exists ? progress.frame.union(save.frame) : save.frame
            guard let area = MovieNightViewport.area(window: bounds, scroll: scroll.frame, top: top,
                      tabs: tabs.exists ? tabs.frame : nil, save: footer) else { break }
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
