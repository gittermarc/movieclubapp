import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func openTime(_ key: String, in app: XCUIApplication) {
        tapForm("selection.edit.\(key)", in: app)
        XCTAssertTrue(app.scrollViews["movieNight.poll.time.scroll"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    /// Two native wheels in the editor, independent from the simulator's
    /// locale, date format, time zone and the day of the transition.
    func setTransitionTime(in app: XCUIApplication) {
        let hour = timeWheel("hour", in: app)
        let minute = timeWheel("minute", in: app)
        XCTAssertEqual(app.scrollViews["movieNight.poll.time.scroll"].pickerWheels.count, 2)
        exposeTimeControl(hour, in: app)
        hour.adjust(toPickerWheelValue: "02")
        if minute.value as? String != "30" {
            minute.adjust(toPickerWheelValue: "30")
        }
        XCTAssertEqual(hour.value as? String, "02")
        XCTAssertEqual(minute.value as? String, "30")
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func timeWheel(_ component: String, in app: XCUIApplication) -> XCUIElement {
        let picker = pollElement("time.\(component)", in: app)
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        if picker.elementType == .pickerWheel { return picker }
        let wheel = picker.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        return wheel
    }

    func chooseOccurrence(_ choice: String, offset: String, in app: XCUIApplication) {
        let button = app.buttons["movieNight.poll.time.occurrence.\(choice)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.label.contains(offset))
        tapTime("occurrence.\(choice)", in: app)
        XCTAssertTrue(button.wait(for: \.isSelected, toEqual: true, timeout: 5))
    }

    func tapTime(_ suffix: String, in app: XCUIApplication, dismisses: Bool = false) {
        let button = app.buttons["movieNight.poll.time.\(suffix)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        if suffix != "cancel" {
            exposeTimeControl(button, in: app)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            XCTAssertGreaterThanOrEqual(button.frame.width, 44)
        }
        XCTAssertTrue(button.isEnabled)
        button.tap()
        if dismisses {
            XCTAssertTrue(app.scrollViews["movieNight.poll.time.scroll"].waitForNonExistence(timeout: 5))
        }
    }

    func assertTimeIssue(_ fragment: String, in app: XCUIApplication) {
        let issue = pollElement("time.issue", in: app)
        XCTAssertTrue(issue.waitForExistence(timeout: 5))
        exposeTimeControl(issue, in: app)
        XCTAssertTrue(issue.label.contains(fragment), issue.label)
    }

    /// The gesture must start inside the sheet on iPad and outside the
    /// picker wheels. A drag in the middle could change the draft time.
    private func exposeTimeControl(_ control: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["movieNight.poll.time.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        let area = scroll.frame.intersection(app.windows.firstMatch.frame)
        let origin = scroll.coordinate(withNormalizedOffset: .zero)
        let x = area.minX - scroll.frame.minX + 8
        let upper = origin.withOffset(CGVector(dx: x, dy: area.height * 0.30))
        let lower = origin.withOffset(CGVector(dx: x, dy: area.height * 0.70))
        for _ in 0..<12 {
            let frame = control.frame
            if area.contains(CGPoint(x: frame.midX, y: frame.midY)), control.isHittable { return }
            let forward = frame.midY > area.midY
            let start = forward ? lower : upper
            start.press(forDuration: 0.1, thenDragTo: forward ? upper : lower,
                        withVelocity: .slow, thenHoldForDuration: 0.25)
        }
        XCTFail("Zeitwahl nicht erreichbar. \(control)")
    }
}
