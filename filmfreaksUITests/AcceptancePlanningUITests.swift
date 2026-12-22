import CoreGraphics
import Foundation
import XCTest

final class AcceptancePlanningUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testExplicitDateAdoptionKeepsItsRealIdentityAfterRelaunchAndOpeningItsResult() {
        let app = launchDatePoll()
        requestDateComparison(in: app)
        assertUnselectedComparison([acceptanceDateOptionID, secondDateOptionID], in: app)
        // The original planning zone is UTC. The device may already show tomorrow.
        let first = assertDateCard(acceptanceDateOptionID, date: firstDateLabel, rank: 1,
            counts: "2 Ja · 0 Vielleicht · 0 Nein · 0 offen", best: true, in: app)
        let second = assertDateCard(secondDateOptionID, date: secondDateLabel, rank: 2,
            counts: "0 Ja · 2 Vielleicht · 0 Nein · 0 offen", in: app)
        XCTAssertLessThan(first.frame.midY, second.frame.midY)
        XCTAssertTrue(first.isEnabled && second.isEnabled)
        chooseDate(acceptanceDateOptionID, in: app)
        let pending = reviewSelectedDate(firstDateLabel, in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
        let cancel = app.buttons["movieNight.poll.finalize.cancel"]
        XCTAssertTrue(cancel.wait(for: \.isHittable, toEqual: true, timeout: 5))
        cancel.tap()
        XCTAssertTrue(pending.waitForNonExistence(timeout: 5))
        XCTAssertTrue(first.wait(for: \.isSelected, toEqual: true, timeout: 5))
        acceptanceStatus("eventCount", equals: "0", in: app)
        let explicitChoice = reviewSelectedDate(firstDateLabel, in: app)
        explicitChoice.tap()
        acceptanceStatus("eventCount", equals: "1", in: app)
        let eventID = app.staticTexts["shell.fixture.acceptance.eventID"].label
        XCTAssertNotNil(UUID(uuidString: eventID))
        XCTAssertEqual(eventID, acceptanceEventID)
        let confirm = app.buttons["movieNight.poll.finalize.confirm"]
        XCTAssertTrue(confirm.wait(for: \.label, toEqual: "Fertig", timeout: 8))
        assertPinnedAction(confirm, in: app)
        confirm.tap()
        XCTAssertTrue(app.buttons["movieNight.poll.result.open"].waitForExistence(timeout: 5))

        reopenResult(afterRestart: app, expectedTime: firstDateLabel)
        let result = app.buttons["movieNight.poll.result.open"]
        reveal(result, in: app)
        result.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        acceptanceStatus("eventID", equals: eventID, in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("ratingCount", equals: "0", in: app)
        let detail = app.scrollViews["movieNight.detail.scroll"]
        XCTAssertTrue(detail.staticTexts["Zusammenhängender Abnahmeabend"].waitForExistence(timeout: 5))
        waitLabel("movieNight.scheduling.author", equals: "Festgelegt von Shell-Profil Eins", in: app)
        // Both profiles said yes in the date poll. Neither has joined the evening yet.
        waitLabel("movieNight.participants.counts", equals: "0 dabei · 0 abgesagt · 2 offen", in: app)
        let join = detail.buttons["Dabei"]
        positionNightAction(join, in: app, scroll: detail, openingCompletion: true)
        XCTAssertFalse(join.isSelected)
        XCTAssertTrue(join.isEnabled)
        join.tap()
        waitLabel("movieNight.planning.feedback", equals: "Gespeichert.", in: app)
        waitLabel("movieNight.participants.counts", equals: "1 dabei · 0 abgesagt · 1 offen", in: app)
        XCTAssertTrue(join.isSelected)
        acceptanceStatus("eventID", equals: acceptanceEventID, in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
    }

    @MainActor
    func testExplicitSecondRankAndDoubleTapCreateOneReservedEvening() {
        let app = launchDatePoll()
        requestDateComparison(in: app)
        assertUnselectedComparison([acceptanceDateOptionID, secondDateOptionID], in: app)
        assertDateCard(secondDateOptionID, date: secondDateLabel, rank: 2,
            counts: "0 Ja · 2 Vielleicht · 0 Nein · 0 offen", in: app)
        chooseDate(acceptanceDateOptionID, in: app)
        chooseDate(secondDateOptionID, in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.option." + acceptanceDateOptionID].isSelected)
        let submit = reviewSelectedDate(secondDateLabel, in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
        keepPollScreen("Rang 2 · Bewusste Auswahl vor der Übernahme", in: app)
        submit.doubleTap()
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("eventID", equals: acceptanceEventID, in: app)
        // A second tap can also dismiss an already completed page.
        let finished = app.buttons.matching(NSPredicate(
            format: "identifier == %@ OR (identifier == %@ AND label == %@)",
            "movieNight.poll.result.open", "movieNight.poll.finalize.confirm", "Fertig")).firstMatch
        XCTAssertTrue(finished.waitForExistence(timeout: 8))
        XCTAssertTrue(finished.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        reopenResult(afterRestart: app, expectedTime: secondDateLabel)
    }

    @MainActor
    func launchDatePoll(advance: Bool = false) -> XCUIApplication {
        let app = launchAcceptance(phase: "planning")
        acceptanceStatus("eventCount", equals: "0", in: app)
        acceptanceStatus("eventID", equals: acceptanceEventID, in: app)
        if advance { acceptanceAction("advanceClock", in: app) }
        acceptanceAction("polls", in: app)
        openStoredDatePoll(acceptanceDatePollID, in: app)
        return app
    }

    @MainActor
    private func reopenResult(afterRestart app: XCUIApplication, expectedTime: String) {
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        acceptanceStatus("eventCount", equals: "1", in: app)
        acceptanceStatus("eventID", equals: acceptanceEventID, in: app)
        acceptanceAction("polls", in: app)
        let row = app.buttons["movieNight.polls.row." + acceptanceDatePollID]
        reveal(row, in: app)
        row.tap()
        let selected = pollElement("result.time", in: app)
        XCTAssertTrue(selected.waitForExistence(timeout: 5))
        XCTAssertTrue(selected.label.contains(expectedTime), selected.label)
        XCTAssertTrue(app.buttons["movieNight.poll.result.open"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.open"].exists)
    }
}
