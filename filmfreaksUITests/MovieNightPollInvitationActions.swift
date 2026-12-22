import CoreGraphics
import Foundation
import XCTest

/// The same editor appears in date review, film creation and existing questions.
@MainActor
extension AppShellUITestCase {
    func assertInvitationTitle(_ title: String, in app: XCUIApplication) {
        let heading = app.buttons["movieNight.poll.invitation.edit"]
        XCTAssertTrue(heading.waitForExistence(timeout: 5))
        XCTAssertEqual(heading.label, "\(title), Einladung bearbeiten")
        XCTAssertGreaterThanOrEqual(heading.frame.height, 44)
    }

    func openInvitation(addingNote: Bool = false, in app: XCUIApplication) {
        let id = addingNote ? "movieNight.poll.invitation.addNote" : "movieNight.poll.invitation.edit"
        let button = app.buttons[id]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        let review = app.scrollViews["movieNight.poll.review.form"]
        if !button.isHittable { revealByScrolling(button, in: app, attempts: 12, scroll: review.exists ? review : nil) }
        XCTAssertTrue(button.isEnabled)
        button.tap()
        XCTAssertTrue(app.scrollViews["movieNight.poll.invitation.editor"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    func invitationField(_ key: String, in app: XCUIApplication) -> XCUIElement {
        let id = "movieNight.poll.invitation." + key
        let field = app.textFields[id].exists ? app.textFields[id] : app.textViews[id]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.label, key == "title" ? "Titel" : "Notiz für die Runde")
        return field
    }

    /// The prefilled titles used here fit on one line. Start at the trailing
    /// edge so the test is independent of localized selection menu commands.
    func replaceInvitationTitle(with replacement: String, in app: XCUIApplication) {
        let field = invitationField("title", in: app)
        let previous = field.value as? String ?? ""
        XCTAssertFalse(previous.isEmpty)
        XCTAssertTrue(field.isHittable)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count))
        let apply = app.buttons["movieNight.poll.invitation.apply"]
        XCTAssertFalse(apply.isEnabled)
        XCTAssertTrue(app.staticTexts["movieNight.poll.invitation.issue"].exists)
        field.typeText(replacement)
        XCTAssertEqual(field.value as? String, replacement)
    }

    func finishInvitation(apply: Bool, in app: XCUIApplication) {
        let id = apply ? "movieNight.poll.invitation.apply" : "movieNight.poll.invitation.cancel"
        let action = app.buttons[id]
        XCTAssertTrue(action.wait(for: \.isHittable, toEqual: true, timeout: 5))
        if apply { assertPinnedActionInEditor(action, in: app) }
        XCTAssertTrue(action.isEnabled)
        action.tap()
        XCTAssertTrue(app.scrollViews["movieNight.poll.invitation.editor"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    private func assertPinnedActionInEditor(_ button: XCUIElement, in app: XCUIApplication) {
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists {
            XCTAssertFalse(button.frame.insetBy(dx: 1, dy: 1).intersects(keyboard.frame))
        }
    }
}
