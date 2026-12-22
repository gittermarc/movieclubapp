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
        assertDirectDetail(title: title, count: 2, in: app)
        waitLabel("movieNight.poll.publication.sync", equals: "Abstimmung gespeichert.", in: app)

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
        returnToPollList(title: title, in: app)
    }

    func assertDirectDetail(title: String, count: Int, in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Terminabstimmung"].waitForExistence(timeout: 8))
        waitLabel("movieNight.poll.detail.title", equals: title, in: app)
        XCTAssertFalse(app.scrollViews["movieNight.polls.list"].exists)
        XCTAssertFalse(app.scrollViews["movieNight.poll.review.form"].exists)
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        let submit = app.buttons["movieNight.poll.saveAnswers"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        XCTAssertFalse(submit.isEnabled)
        let answers = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "movieNight.poll.answer."))
        XCTAssertEqual(answers.count, count)
        for answer in answers.allElementsBoundByIndex {
            XCTAssertEqual(answer.value as? String, "Offen")
        }
    }

    func returnToPollList(title: String, pollID: String? = nil, in app: XCUIApplication) {
        let close = app.buttons["movieNight.poll.detail.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.scrollViews["movieNight.polls.list"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.scrollViews["movieNight.poll.create.form"].exists)
        let match = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                "movieNight.polls.row.", title)
        let row = app.buttons.matching(match).firstMatch
        reveal(row, in: app)
        XCTAssertEqual(app.buttons.matching(match).count, 1)
        if let pollID { XCTAssertEqual(row.identifier, "movieNight.polls.row.\(pollID)") }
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
