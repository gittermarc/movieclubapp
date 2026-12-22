import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func publishOctoberPoll(days: [Int], in app: XCUIApplication) -> [String] {
        openDateForm(in: app)
        for day in days { tapForm("calendar.day.2030-10-\(day)", in: app) }
        let title = "Filmabend im Oktober"
        startReview(count: days.count, title: title, in: app)
        app.buttons["movieNight.poll.create.save"].tap()
        assertDirectDetail(title: title, count: days.count, in: app)
        let ids = days.map { answerID(containing: "\($0).10.2030, 20:00 Uhr", in: app) }
        XCTAssertEqual(Set(ids).count, days.count)
        let positions = ids.map { pollElement("answer.\($0)", in: app).frame.midY }
        for (first, next) in zip(positions, positions.dropFirst()) { XCTAssertLessThan(first, next) }
        return ids
    }

    func answerID(containing date: String, in app: XCUIApplication) -> String {
        let prefix = "movieNight.poll.answer."
        let query = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", prefix, date))
        XCTAssertEqual(query.count, 1, date)
        let id = String(query.firstMatch.identifier.dropFirst(prefix.count))
        XCTAssertNotNil(UUID(uuidString: id))
        return id
    }
}

@MainActor
extension AcceptanceJourneyUITestCase {
    /// One actual button tap. A menu, a missing selection trait or an
    /// unchanged card fails here without a second attempt.
    func tapDecision(_ choice: String, option id: String, expecting value: String, in app: XCUIApplication) {
        let answer = pollElement("answer.\(id)", in: app)
        XCTAssertTrue(answer.label.hasPrefix("Meine Antwort für "), answer.label)
        let date = answer.label.replacingOccurrences(of: "Meine Antwort für ", with: "")
        let suffix = "choice.\(choice).\(id)"
        let button = app.buttons["movieNight.poll.\(suffix)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.label.contains(choice == "open" ? "Zurücksetzen" : value), button.label)
        XCTAssertTrue(button.label.contains(date), button.label)
        XCTAssertFalse(button.isSelected)
        tapForm(suffix, in: app)
        assertAnswer(id, equals: value, in: app)
        if choice == "open" {
            XCTAssertTrue(button.waitForNonExistence(timeout: 5))
        } else {
            XCTAssertTrue(button.isSelected)
        }
    }

    func assertAnswer(_ id: String, equals value: String, in app: XCUIApplication) {
        let answer = pollElement("answer.\(id)", in: app)
        XCTAssertTrue(answer.waitForExistence(timeout: 5))
        if answer.value as? String != value {
            let predicate = NSPredicate(format: "value == %@", value)
            let expected = XCTNSPredicateExpectation(predicate: predicate, object: answer)
            XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed, answer.label)
        }
        XCTAssertEqual(answer.value as? String, value, answer.label)
        for (choice, title) in [("yes", "Passt"), ("maybe", "Vielleicht"), ("no", "Passt nicht")] {
            let item = app.buttons["movieNight.poll.choice.\(choice).\(id)"]
            XCTAssertTrue(item.exists)
            XCTAssertEqual(item.isSelected, title == value, title)
        }
        XCTAssertEqual(app.buttons["movieNight.poll.choice.open.\(id)"].exists, value != "Offen")
    }

    func assertCounts(_ id: String, equalTo value: String, in app: XCUIApplication) {
        let counts = app.buttons["movieNight.poll.counts.\(id)"]
        XCTAssertTrue(counts.waitForExistence(timeout: 5))
        let date = pollElement("answer.\(id)", in: app).label.replacingOccurrences(of: "Meine Antwort für ", with: "")
        XCTAssertTrue(counts.label.contains(date), counts.label)
        XCTAssertEqual(counts.value as? String, value, counts.label)
    }

    func openStoredDatePoll(_ id: String, in app: XCUIApplication) {
        let row = app.buttons["movieNight.polls.row.\(id)"]
        reveal(row, in: app)
        row.tap()
        waitLabel("movieNight.poll.question", equals: "Wann kannst du?", in: app)
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].waitForExistence(timeout: 5))
    }
}
