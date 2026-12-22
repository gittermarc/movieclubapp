import CoreGraphics
import Foundation
import XCTest

@MainActor
extension AcceptancePlanningUITests {
    func testContinueEditingKeepsTheDraftUntilTheCreatorExplicitlyDiscardsIt() {
        let app = launchDatePoll()
        tapDecision("no", option: acceptanceDateOptionID, expecting: "Passt nicht", in: app)
        let saved = "2 Ja · 0 Vielleicht · 0 Nein · 0 offen"
        assertCounts(acceptanceDateOptionID, equalTo: saved, in: app)
        resolveAnswerDraft("Weiter bearbeiten", in: app)
        waitLabel("movieNight.poll.progress", equals: "2 von 2 beantwortet · Entwurf", in: app)
        XCTAssertFalse(app.scrollViews["movieNight.poll.finalize"].exists)
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        assertAnswer(acceptanceDateOptionID, equals: "Passt nicht", in: app)
        assertCounts(acceptanceDateOptionID, equalTo: saved, in: app)

        resolveAnswerDraft("Änderungen verwerfen", in: app)
        assertUnselectedComparison([acceptanceDateOptionID, secondDateOptionID], in: app)
        assertDateCard(acceptanceDateOptionID, date: firstDateLabel, rank: 1,
            counts: saved, best: true, in: app)
        let close = app.buttons["movieNight.poll.finalize.close"]
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertTrue(close.label.contains("Zur Abstimmung"), close.label)
        close.tap()
        waitLabel("movieNight.poll.question", equals: "Wann kannst du?", in: app)
        assertAnswer(acceptanceDateOptionID, equals: "Passt", in: app)
        assertAnswer(secondDateOptionID, equals: "Vielleicht", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        acceptanceStatus("eventCount", equals: "0", in: app)
    }

    func testSaveAndContinueUsesNewlyAcceptedVotesAndShowsTheTieAfterTheTransition() {
        let app = launchDatePoll()
        // The second profile keeps its original yes and maybe in that order.
        tapDecision("maybe", option: acceptanceDateOptionID, expecting: "Vielleicht", in: app)
        tapDecision("yes", option: secondDateOptionID, expecting: "Passt", in: app)
        assertCounts(acceptanceDateOptionID, equalTo: "2 Ja · 0 Vielleicht · 0 Nein · 0 offen", in: app)
        assertCounts(secondDateOptionID, equalTo: "0 Ja · 2 Vielleicht · 0 Nein · 0 offen", in: app)
        resolveAnswerDraft("Speichern und weiter", in: app)
        assertUnselectedComparison([acceptanceDateOptionID, secondDateOptionID], in: app)
        let tie = "1 Ja · 1 Vielleicht · 0 Nein · 0 offen"
        let first = assertDateCard(acceptanceDateOptionID, date: firstDateLabel, rank: 1,
            counts: tie, tied: true, in: app)
        let second = assertDateCard(secondDateOptionID, date: secondDateLabel, rank: 1,
            counts: tie, tied: true, in: app)
        XCTAssertLessThan(first.frame.midY, second.frame.midY)
        tapForm("finalize.names." + acceptanceDateOptionID, in: app)
        for (memberID, name, vote) in [
            ("322334E4-7671-4443-B50B-D159BEE8EC05", "Shell-Profil Eins", "Vielleicht"),
            ("F9A2A089-FDBB-4324-8B25-C2A3747D078A", "Shell-Profil Zwei", "Passt")
        ] {
            let item = pollElement("finalize.member.\(acceptanceDateOptionID).\(memberID)", in: app)
            XCTAssertTrue(item.waitForExistence(timeout: 5))
            XCTAssertTrue(item.label.contains(name), item.label)
            XCTAssertEqual(item.value as? String, vote)
        }
        XCTAssertFalse(first.isSelected || second.isSelected)
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.confirm"].isEnabled)
        keepPollScreen("Gleichstand · gespeicherte Namen nach Speichern und weiter", in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
        acceptanceAction("polls", in: app)
        openStoredDatePoll(acceptanceDatePollID, in: app)
        assertAnswer(acceptanceDateOptionID, equals: "Vielleicht", in: app)
        assertAnswer(secondDateOptionID, equals: "Passt", in: app)
        assertCounts(acceptanceDateOptionID, equalTo: tie, in: app)
        assertCounts(secondDateOptionID, equalTo: tie, in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
    }

    func testElapsedDateCannotBeChosenButTheLastFutureDateRemainsAvailable() {
        let app = launchDatePoll(advance: true)
        requestDateComparison(in: app)
        assertUnselectedComparison([acceptanceDateOptionID, secondDateOptionID], in: app)
        let past = app.buttons["movieNight.poll.finalize.option." + acceptanceDateOptionID]
        XCTAssertTrue(past.label.contains(firstDateLabel), past.label)
        XCTAssertTrue((past.value as? String)?.contains("Inzwischen vergangen") == true)
        XCTAssertFalse(past.isEnabled)
        let future = app.buttons["movieNight.poll.finalize.option." + secondDateOptionID]
        XCTAssertTrue(future.isEnabled)
        chooseDate(secondDateOptionID, in: app)
        reviewSelectedDate(secondDateLabel, in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
    }
}
