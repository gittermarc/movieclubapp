#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

/// The simulator sees only the published controls, never the app's model.
enum YearInReviewGeometryUI: String, CaseIterable {
    case card, story

    var choiceID: String { "yearInReview.card.geometry." + rawValue }
    var caption: String { self == .card ? "Karte · 4:5" : "Story · 9:16" }
}

@MainActor
extension YearInReviewUIFlow where Self: AppShellUITestCase {
    func checkGeometry(_ expected: YearInReviewGeometryUI, in app: XCUIApplication) {
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        for format in YearInReviewGeometryUI.allCases {
            let choices = editor.buttons.matching(identifier: format.choiceID)
            let button = choices.firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8))
            XCTAssertEqual(choices.count, 1)
            XCTAssertEqual(button.label, format.caption)
            XCTAssertTrue(button.wait(for: \.isSelected, toEqual: format == expected, timeout: 8))
            XCTAssertGreaterThanOrEqual(button.frame.width, 44)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            XCTAssertTrue(button.isEnabled)
        }
        XCTAssertFalse(editor.staticTexts["yearInReview.card.ready"].exists)
        XCTAssertFalse(editor.buttons["yearInReview.card.share"].exists)
        XCTAssertFalse(editor.staticTexts["yearInReview.card.localReceipt"].exists)
        XCTAssertFalse(editor.descendants(matching: .any)["yearInReview.card.previewContent"].exists)
    }

    func chooseGeometry(_ next: YearInReviewGeometryUI, from previous: YearInReviewGeometryUI,
                        in app: XCUIApplication) {
        XCTAssertNotEqual(previous, next)
        checkGeometry(previous, in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        let text = editor.staticTexts["yearInReview.card.text"]
        XCTAssertTrue(text.waitForExistence(timeout: 8))
        let copy = text.label
        XCTAssertFalse(copy.isEmpty)
        let button = editor.buttons[next.choiceID]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(button, scroll: editor, below: header, in: app, centerWrappedStats: true)
        XCTAssertTrue(button.isHittable)
        button.tap()
        checkGeometry(next, in: app)
        XCTAssertTrue(editor.buttons["yearInReview.card.preview"].waitForExistence(timeout: 8))
        XCTAssertFalse(editor.buttons["yearInReview.card.cancel"].exists)
        XCTAssertEqual(text.label, copy)
    }

    func checkReadyGeometry(_ expected: YearInReviewGeometryUI, in app: XCUIApplication) {
        let editor = app.scrollViews["yearInReview.card.scroll"]
        let groups = editor.descendants(matching: .any).matching(identifier: "yearInReview.card.previewContent")
        let group = groups.firstMatch
        XCTAssertTrue(group.waitForExistence(timeout: 8))
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(group.staticTexts["yearInReview.card.geometry.ready"].label, expected.caption)
        XCTAssertEqual(group.staticTexts.matching(identifier: "yearInReview.card.ready").count, 1)
        XCTAssertEqual(group.staticTexts.matching(identifier: "yearInReview.card.text").count, 1)
        XCTAssertEqual(editor.staticTexts.matching(identifier: "yearInReview.card.text").count, 1)
        XCTAssertFalse(group.images.firstMatch.exists)
        XCTAssertFalse(editor.buttons["yearInReview.card.preview"].exists)
        for format in YearInReviewGeometryUI.allCases {
            XCTAssertFalse(editor.buttons[format.choiceID].exists)
        }
    }

    /// The lower edge of the decorative bitmap is just above the edit button.
    /// Scroll the real page instead of making the image an accessibility target.
    func revealTicketStub(in app: XCUIApplication) {
        let editor = app.scrollViews["yearInReview.card.scroll"]
        let edit = editor.buttons["yearInReview.card.edit"]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(edit, scroll: editor, below: header, in: app, centerWrappedStats: true)
        XCTAssertTrue(edit.isHittable)
        checkReadyGeometry(.story, in: app)
    }

    func captureGeometry(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "TMC-Filmjahr-PR08-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
#endif
