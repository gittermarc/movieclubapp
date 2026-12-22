import CoreGraphics
import UIKit
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testPreviousVotesAndNewDraftSurviveCancelledTabChange() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("advanceClock", in: app)
        acceptanceAction("polls", in: app)
        openStoredDatePoll(acceptanceDatePollID, in: app)
        let past = acceptanceDateOptionID
        let upcoming = "0A110000-0000-4000-8000-000000000004"
        XCTAssertEqual(answerID(containing: "18.10.2030, 22:30 Uhr", in: app), past)
        XCTAssertEqual(answerID(containing: "19.10.2030, 23:30 Uhr", in: app), upcoming)
        waitLabel("movieNight.poll.past.\(past)", equals: "Inzwischen vergangen", in: app)
        assertCounts(past, equalTo: "2 Ja · 0 Vielleicht · 0 Nein · 0 offen", in: app)
        assertAnswer(upcoming, equals: "Vielleicht", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        tapDecision("no", option: upcoming, expecting: "Passt nicht", in: app)
        waitLabel("movieNight.poll.progress", equals: "1 von 1 beantwortet · Entwurf", in: app)
        assertCounts(upcoming, equalTo: "0 Ja · 2 Vielleicht · 0 Nein · 0 offen", in: app)
        tapForm("counts.\(upcoming)", in: app)
        checkStoredNames(for: upcoming, in: app)
        keepPollScreen("Abweichende eigene Wahl · Gespeicherte Stimmen", in: app)

        requestNativeTab("Filme", in: app)
        let discard = app.buttons["Eingaben verwerfen"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        keepAnswerDraft(discard: discard, in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        assertAnswer(upcoming, equals: "Passt nicht", in: app)
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        checkStoredNames(for: upcoming, in: app)

        requestNativeTab("Filme", in: app)
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        selectTab("Club", rawValue: "club", in: app)
        XCTAssertTrue(app.scrollViews["movieNight.polls.list"].waitForExistence(timeout: 5))
        openStoredDatePoll(acceptanceDatePollID, in: app)
        assertAnswer(upcoming, equals: "Vielleicht", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        acceptanceStatus("eventCount", equals: "0", in: app)
    }

    private func checkStoredNames(for id: String, in app: XCUIApplication) {
        for (member, name) in [
            ("322334E4-7671-4443-B50B-D159BEE8EC05", "Shell-Profil Eins"),
            ("F9A2A089-FDBB-4324-8B25-C2A3747D078A", "Shell-Profil Zwei")
        ] {
            let row = pollElement("member.\(id).\(member)", in: app)
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            XCTAssertTrue(row.label.contains(name), row.label)
            XCTAssertTrue(row.label.contains("19.10.2030, 23:30 Uhr"), row.label)
            XCTAssertEqual(row.value as? String, "Vielleicht")
        }
    }

    private func keepAnswerDraft(discard: XCUIElement, in app: XCUIApplication) {
        let keep = app.buttons["Weiter bearbeiten"]
        if UIDevice.current.userInterfaceIdiom == .pad && !keep.exists {
            // A regular-width confirmation popover can omit the cancel button.
            // Dismiss on the opposite side to exercise the same binding.
            let window = app.windows.firstMatch
            let x: CGFloat = discard.frame.midX > window.frame.midX ? 0.07 : 0.93
            window.coordinate(withNormalizedOffset: .init(dx: x, dy: 0.3)).tap()
        } else {
            XCTAssertTrue(keep.waitForExistence(timeout: 5))
            keep.tap()
        }
        XCTAssertTrue(discard.waitForNonExistence(timeout: 5))
    }
}
