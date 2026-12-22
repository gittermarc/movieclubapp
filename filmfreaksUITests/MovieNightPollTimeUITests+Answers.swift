import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testPartialAnswerAndResetAreSavedOnlyOnRequestAndSurviveOfflineRestart() {
        let app = launchAcceptance(phase: "poll-invitation")
        acceptanceAction("polls", in: app)
        let options = publishOctoberPoll(days: [25, 26], in: app)
        let ids = pendingInvitationIDs(in: app)
        let open = "0 Ja · 0 Vielleicht · 0 Nein · 2 offen"
        let partial = "0 Ja · 1 Vielleicht · 0 Nein · 1 offen"

        tapDecision("maybe", option: options[0], expecting: "Vielleicht", in: app)
        assertAnswer(options[1], equals: "Offen", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.allOpen"].exists)
        waitLabel("movieNight.poll.progress", equals: "1 von 2 beantwortet · Entwurf", in: app)
        assertCounts(options[0], equalTo: open, in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app), ids)
        keepPollScreen("Teilantwort · Gespeichert sind noch beide offen", in: app)
        saveOffline(remainingAnswers: 1, in: app)
        assertCounts(options[0], equalTo: partial, in: app)
        assertCounts(options[1], equalTo: open, in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: 1), ids)

        restartOfflinePoll(ids, answerWrites: 1, in: app)
        assertAnswer(options[0], equals: "Vielleicht", in: app)
        assertAnswer(options[1], equals: "Offen", in: app)
        tapDecision("open", option: options[0], expecting: "Offen", in: app)
        waitLabel("movieNight.poll.progress", equals: "0 von 2 beantwortet · Entwurf", in: app)
        assertCounts(options[0], equalTo: partial, in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: 1), ids)
        saveOffline(remainingAnswers: 0, in: app)
        assertCounts(options[0], equalTo: open, in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: 2), ids)

        // The withdrawal is another receipt for the same member, with an
        // empty answer set. A missing ballot would also look open in the UI.
        restartOfflinePoll(ids, answerWrites: 2, in: app)
        for option in options {
            assertAnswer(option, equals: "Offen", in: app)
            assertCounts(option, equalTo: open, in: app)
        }
    }

    private func saveOffline(remainingAnswers: Int, in app: XCUIApplication) {
        let submit = app.buttons["movieNight.poll.saveAnswers"]
        assertPinnedAction(submit, in: app)
        XCTAssertTrue(submit.label.contains("Antworten speichern"))
        XCTAssertTrue(submit.isEnabled)
        submit.tap()
        waitLabel("movieNight.poll.feedback", equals: "Lokal gespeichert – Synchronisierung ausstehend.", in: app)
        waitLabel("movieNight.poll.progress", equals: "\(remainingAnswers) von 2 beantwortet · Lokal gespeichert", in: app)
        XCTAssertFalse(submit.isEnabled)
        assertPendingSync(in: app)
    }

    private func restartOfflinePoll(_ ids: [String], answerWrites: Int, in app: XCUIApplication) {
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: answerWrites), ids)
        acceptanceAction("polls", in: app)
        openStoredDatePoll(ids[0], in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
        assertPendingSync(in: app)
    }

    private func assertPendingSync(in app: XCUIApplication) {
        let sync = pollElement("sync", in: app)
        XCTAssertTrue(sync.waitForExistence(timeout: 5))
        XCTAssertTrue(sync.label.contains("Deine Antwort lokal dauerhaft gespeichert"), sync.label)
        XCTAssertTrue(sync.label.contains("Synchronisierung ausstehend"), sync.label)
    }
}
