import Foundation
import XCTest

final class AcceptancePlanningUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testExplicitDateAdoptionKeepsItsRealIdentityAfterRelaunchAndOpeningItsResult() {
        let app = launchAcceptance(phase: "planning")
        acceptanceStatus("eventCount", equals: "0", in: app)
        acceptanceAction("polls", in: app)
        let row = app.buttons["movieNight.polls.row.\(acceptanceDatePollID)"]
        reveal(row, in: app)
        row.tap()
        let open = app.buttons["movieNight.poll.finalize.open"]
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].waitForExistence(timeout: 5))
        exposeInput(open, in: app)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        let option = app.buttons["movieNight.poll.finalize.option.\(acceptanceDateOptionID)"]
        reveal(option, in: app)
        XCTAssertTrue(option.isEnabled)
        // This older fixture was explicitly planned in UTC. In Berlin the
        // same instant is already the following day.
        XCTAssertTrue(option.label.contains("Freitag, 18.10.2030, 22:30 Uhr"))
        option.tap()
        let confirm = app.buttons["movieNight.poll.finalize.confirm"]
        reveal(confirm, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.poll.finalize.confirm").count, 1)
        XCTAssertTrue(confirm.isEnabled)
        confirm.tap()
        let explicitChoice = app.buttons["Diesen Termin festlegen"]
        XCTAssertTrue(explicitChoice.waitForExistence(timeout: 5))
        explicitChoice.tap()
        acceptanceStatus("eventCount", equals: "1", in: app)
        let eventID = app.staticTexts["shell.fixture.acceptance.eventID"].label
        XCTAssertNotNil(UUID(uuidString: eventID))
        let finished = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Fertig"), object: confirm)
        XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 8), .completed)
        confirm.tap()
        XCTAssertTrue(app.buttons["movieNight.poll.result.open"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("eventID", equals: eventID, in: app)
        acceptanceAction("polls", in: app)
        reveal(row, in: app)
        row.tap()
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.open"].exists)
        let selected = app.descendants(matching: .any).matching(identifier: "movieNight.poll.result.time").firstMatch
        XCTAssertTrue(selected.waitForExistence(timeout: 5))
        XCTAssertTrue(selected.label.contains("Freitag, 18.10.2030, 22:30 Uhr"))
        let result = app.buttons["movieNight.poll.result.open"]
        reveal(result, in: app)
        result.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        acceptanceStatus("eventID", equals: eventID, in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("ratingCount", equals: "0", in: app)
    }
}
