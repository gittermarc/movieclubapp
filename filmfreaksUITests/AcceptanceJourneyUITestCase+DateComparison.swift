import CoreGraphics
import Foundation
import XCTest

@MainActor
extension AcceptanceJourneyUITestCase {
    var secondDateOptionID: String { "0A110000-0000-4000-8000-000000000004" }
    var firstDateLabel: String { "Freitag, 18.10.2030, 22:30 Uhr" }
    var secondDateLabel: String { "Samstag, 19.10.2030, 23:30 Uhr" }

    func requestDateComparison(in app: XCUIApplication) {
        let open = app.buttons["movieNight.poll.finalize.open"]
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].waitForExistence(timeout: 5))
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        XCTAssertTrue(open.label.contains("Termin festlegen"), open.label)
        tapForm("finalize.open", in: app)
    }

    func resolveAnswerDraft(_ action: String, in app: XCUIApplication) {
        requestDateComparison(in: app)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let choices = ["Speichern und weiter", "Änderungen verwerfen", "Weiter bearbeiten"]
        for title in choices {
            XCTAssertEqual(alert.buttons.matching(NSPredicate(format: "label == %@", title)).count, 1, title)
        }
        let button = alert.buttons[action]
        XCTAssertTrue(button.isEnabled)
        button.tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 8))
    }

    func assertUnselectedComparison(_ ids: [String], in app: XCUIApplication) {
        waitLabel("movieNight.poll.finalize.question", equals: "Welcher Abend passt?", in: app)
        let scroll = app.scrollViews["movieNight.poll.finalize"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].exists)
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@",
                                                        "movieNight.poll.finalize.option."))
        XCTAssertEqual(choices.count, ids.count)
        for id in ids {
            let item = app.buttons["movieNight.poll.finalize.option." + id]
            XCTAssertTrue(item.exists, id)
            XCTAssertFalse(item.isSelected)
            XCTAssertGreaterThanOrEqual(item.frame.height, 44)
            XCTAssertGreaterThanOrEqual(item.frame.width, 44)
        }
        let confirm = app.buttons["movieNight.poll.finalize.confirm"]
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.poll.finalize.confirm").count, 1)
        XCTAssertTrue(confirm.label.contains("Termin prüfen"), confirm.label)
        XCTAssertFalse(confirm.isEnabled)
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.submit"].exists)
    }

    @discardableResult
    func assertDateCard(_ id: String, date: String, rank: Int, counts: String,
                        best: Bool = false, tied: Bool = false, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons["movieNight.poll.finalize.option." + id]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.label.contains(date), button.label)
        let value = button.value as? String ?? ""
        XCTAssertTrue(value.contains("Rang \(rank)"), value)
        XCTAssertTrue(value.contains(counts), value)
        XCTAssertEqual(value.contains("Passt am besten"), best, value)
        XCTAssertEqual(value.contains("Gleichstand"), tied, value)
        return button
    }

    func chooseDate(_ id: String, in app: XCUIApplication) {
        let option = tapForm("finalize.option." + id, in: app)
        XCTAssertTrue(option.wait(for: \.isSelected, toEqual: true, timeout: 5))
        let choices = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "movieNight.poll.finalize.option."))
        let selected = choices.allElementsBoundByIndex.filter { $0.isSelected }
        XCTAssertEqual(selected.count, 1)
    }

    @discardableResult
    func reviewSelectedDate(_ label: String, in app: XCUIApplication) -> XCUIElement {
        let confirm = app.buttons["movieNight.poll.finalize.confirm"]
        XCTAssertTrue(confirm.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        assertPinnedAction(confirm, in: app)
        confirm.tap()
        let exactTime = pollElement("finalize.selectedTime", in: app)
        XCTAssertTrue(exactTime.waitForExistence(timeout: 5))
        XCTAssertTrue(exactTime.label.contains(label), exactTime.label)
        XCTAssertTrue(app.staticTexts["Auch deine Teilnahme bleibt offen. Der Film wird später gewählt."].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "movieNight.poll.finalize.option.")).count, 0)
        let submit = app.buttons["movieNight.poll.finalize.submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        XCTAssertEqual(submit.label, "Diesen Termin festlegen")
        XCTAssertTrue(submit.isEnabled)
        assertPinnedAction(submit, in: app)
        let cancel = app.buttons["movieNight.poll.finalize.cancel"]
        XCTAssertTrue(cancel.exists)
        XCTAssertTrue(cancel.label.contains("Abbrechen"))
        return submit
    }
}
