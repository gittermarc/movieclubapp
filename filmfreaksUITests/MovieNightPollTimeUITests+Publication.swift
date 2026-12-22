import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func publishAndAnswerAutumnPoll(titled title: String, in app: XCUIApplication) {
        let save = app.buttons["movieNight.poll.create.save"]
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        assertPinnedAction(save, in: app)
        keepPollScreen("Drive-In · Zweite Ortszeit", in: app)
        save.tap()
        XCTAssertTrue(save.wait(for: \.label, toEqual: "Fertig", timeout: 8))
        save.tap()
        XCTAssertTrue(app.scrollViews["movieNight.polls.list"].waitForExistence(timeout: 5))

        let match = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                "movieNight.polls.row.", title)
        let row = app.buttons.matching(match).firstMatch
        reveal(row, in: app)
        XCTAssertEqual(app.buttons.matching(match).count, 1)
        row.tap()
        XCTAssertTrue(app.navigationBars["Terminabstimmung"].waitForExistence(timeout: 5))

        let first = answer("UTC+02:00", choice: "yes", value: "Passt", in: app)
        let last = answer("UTC+01:00", choice: "no", value: "Passt nicht", in: app)
        XCTAssertNotEqual(first.identifier, last.identifier)
        let submit = app.buttons["movieNight.poll.saveAnswers"]
        assertPinnedAction(submit, in: app)
        XCTAssertTrue(submit.isEnabled)
        submit.tap()
        let feedback = app.staticTexts["movieNight.poll.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 8))
        XCTAssertTrue(["Lokal gespeichert – Synchronisierung ausstehend.", "Gespeichert."].contains(feedback.label))
        XCTAssertFalse(submit.isEnabled)
        XCTAssertEqual(first.value as? String, "Passt")
        XCTAssertEqual(last.value as? String, "Passt nicht")
        acceptanceStatus("eventCount", equals: "1", in: app)
    }

    private func answer(_ offset: String, choice: String, value: String, in app: XCUIApplication) -> XCUIElement {
        let label = "Sonntag, 27.10.2030, 02:30 Uhr (\(offset))"
        let selector = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                   "movieNight.poll.answer.", label)
        let menu = app.descendants(matching: .any).matching(selector).firstMatch
        reveal(menu, in: app)
        XCTAssertTrue(menu.isEnabled)
        XCTAssertGreaterThanOrEqual(menu.frame.height, 44)
        XCTAssertEqual(menu.value as? String, "Offen")
        menu.tap()
        let item = pollElement("choice.\(choice)", in: app)
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
        XCTAssertTrue(item.waitForNonExistence(timeout: 5))
        XCTAssertEqual(menu.value as? String, value)
        return menu
    }
}
