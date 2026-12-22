import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testSuggestedInvitationCorrectsDatesAndDoubleTapPublishesOnePendingPollWithoutKeyboard() {
        let app = launchAcceptance(phase: "poll-invitation")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        nextMonths(["November 2030", "Dezember 2030", "Januar 2031"], in: app)
        for day in ["03", "10", "17"] {
            tapForm("calendar.day.2031-01-\(day)", in: app)
        }
        openTime("2031-01-10.2000", in: app)
        tapTime("preset.1930", in: app)
        tapTime("change", in: app, dismisses: true)
        let edited = assertSelection("2031-01-10.1930", contains: "Einzelzeit", in: app)
        exposeInput(edited, in: app)
        let position = edited.frame.midY
        let title = "Filmabend im Januar"
        startReview(count: 3, title: title, in: app)
        assertJanuaryOptions(middle: "1930", time: "19:30", in: app)
        assertUnpublished(in: app)
        returnToCalendar(in: app)
        assertMonth("Januar 2031", in: app)
        assertCount(3, in: app)
        XCTAssertTrue(edited.isHittable)
        XCTAssertEqual(edited.frame.midY, position, accuracy: 3)
        openTime("2031-01-10.1930", in: app)
        tapTime("preset.2015", in: app)
        tapTime("change", in: app, dismisses: true)
        startReview(count: 3, title: title, in: app)
        assertJanuaryOptions(middle: "2015", time: "20:15", in: app)
        XCTAssertFalse(pollElement("review.option.2031-01-10.1930", in: app).exists)
        assertUnpublished(in: app)
        keepPollScreen("Januar · Korrigierte Vorschau vor der Veröffentlichung", in: app)
        let save = app.buttons["movieNight.poll.create.save"]
        assertPinnedAction(save, in: app)
        save.doubleTap()
        assertDirectDetail(title: title, count: 3, in: app)
        let sync = pollElement("publication.sync", in: app)
        XCTAssertTrue(sync.waitForExistence(timeout: 5))
        XCTAssertTrue(sync.label.contains("Lokal gespeichert") && sync.label.contains("ausstehend"), sync.label)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
            "movieNight.poll.answer.", "Freitag, 10.01.2031, 20:15 Uhr")).firstMatch.exists)
        let ids = pendingInvitationIDs(in: app)
        returnToPollList(title: title, pollID: ids[0], in: app)

        // Reload the exact same isolated files. The fixture restores the actual
        // journal without seeding a second poll or recreating a missing receipt.
        app.terminate()
        app.launch()
        waitForAcceptance(in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app), ids)
    }

    func startReview(count: Int, title: String, in app: XCUIApplication) {
        let review = app.buttons["movieNight.poll.create.review"]
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertTrue(review.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        XCTAssertTrue(review.label.contains("Termine prüfen (\(count))"), review.label)
        assertPinnedAction(review, in: app)
        review.tap()
        XCTAssertTrue(app.scrollViews["movieNight.poll.review.form"].waitForExistence(timeout: 5))
        XCTAssertFalse(pollElement("invitation.editor", in: app).exists)
        XCTAssertFalse(pollElement("invitation.title", in: app).exists)
        XCTAssertFalse(pollElement("invitation.note", in: app).exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        assertInvitationTitle(title, in: app)
        let notice = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@",
            "Nach der Veröffentlichung bleiben die Termine fest")).firstMatch
        XCTAssertTrue(notice.exists)
        XCTAssertEqual(app.buttons["movieNight.poll.review.change"].label, "Termine ändern")
        let save = app.buttons["movieNight.poll.create.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(save.label.contains("Abstimmung veröffentlichen"), save.label)
        assertPinnedAction(save, in: app)
    }

    func returnToCalendar(in app: XCUIApplication) {
        let change = tapForm("review.change", in: app)
        XCTAssertTrue(change.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.scrollViews["movieNight.poll.create.form"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    @discardableResult
    func assertReviewOption(_ key: String, contains text: String, in app: XCUIApplication) -> XCUIElement {
        let option = pollElement("review.option.\(key)", in: app)
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        XCTAssertTrue(option.label.contains(text), option.label)
        return option
    }

    func assertUnpublished(in app: XCUIApplication) {
        acceptanceStatus("invitationPolls", equals: "0", in: app)
        acceptanceStatus("invitationReceipts", equals: "0", in: app)
        acceptanceStatus("invitationQueued", equals: "no", in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
    }

    private func assertJanuaryOptions(middle: String, time: String, in app: XCUIApplication) {
        let first = assertReviewOption("2031-01-03.2000", contains: "Freitag, 03.01.2031, 20:00 Uhr", in: app)
        let edited = assertReviewOption("2031-01-10.\(middle)", contains: "Freitag, 10.01.2031, \(time) Uhr", in: app)
        let last = assertReviewOption("2031-01-17.2000", contains: "Freitag, 17.01.2031, 20:00 Uhr", in: app)
        XCTAssertLessThan(first.frame.minY, edited.frame.minY)
        XCTAssertLessThan(edited.frame.minY, last.frame.minY)
    }

    func pendingInvitationIDs(in app: XCUIApplication, answerWrites: Int = 0) -> [String] {
        acceptanceStatus("invitationPolls", equals: "1", in: app)
        acceptanceStatus("invitationReceipts", equals: String(1 + answerWrites), in: app)
        acceptanceStatus("invitationBallots", equals: answerWrites > 0 ? "1" : "0", in: app)
        acceptanceStatus("eventCount", equals: "0", in: app)
        acceptanceStatus("invitationQueued", equals: "yes", in: app)
        let ids = ["PollID", "ResultID", "OperationID"].map { suffix in
            app.staticTexts["shell.fixture.acceptance.invitation\(suffix)"].label
        }
        XCTAssertTrue(ids.allSatisfy { UUID(uuidString: $0) != nil })
        XCTAssertEqual(Set(ids + [acceptanceDatePollID, acceptanceEventID]).count, 5)
        return ids
    }
}
