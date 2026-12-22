import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testInvitationCancellationLimitsAndResetKeepTheSameDraftUntilPublication() {
        let app = launchAcceptance(phase: "poll-invitation")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        tapForm("calendar.day.2030-10-25", in: app)
        tapForm("calendar.day.2030-10-26", in: app)
        startReview(count: 2, title: "Filmabend im Oktober", in: app)
        openInvitation(in: app)
        XCTAssertFalse(pollElement("invitation.titleCount", in: app).exists)
        XCTAssertFalse(pollElement("invitation.note", in: app).exists)
        XCTAssertFalse(pollElement("invitation.reset", in: app).exists)
        let eighty = String(repeating: "1", count: 80)
        replaceInvitationTitle(with: eighty, in: app)
        waitLabel("movieNight.poll.invitation.titleCount", equals: "80 von 80 Zeichen", in: app)
        let apply = app.buttons["movieNight.poll.invitation.apply"]
        XCTAssertTrue(apply.isEnabled)
        let title = invitationField("title", in: app)
        title.typeText("2")
        waitLabel("movieNight.poll.invitation.titleCount", equals: "81 von 80 Zeichen", in: app)
        XCTAssertEqual(title.value as? String, eighty + "2")
        XCTAssertFalse(apply.isEnabled)
        finishInvitation(apply: false, in: app)
        assertInvitationTitle("Filmabend im Oktober", in: app)

        openInvitation(addingNote: true, in: app)
        XCTAssertFalse(pollElement("invitation.noteCount", in: app).exists)
        let note = invitationField("note", in: app)
        note.tap()
        let text = "Kino im Hof\nPopcorn ist da"
        note.typeText(text)
        XCTAssertEqual(note.value as? String, text)
        finishInvitation(apply: true, in: app)
        waitLabel("movieNight.poll.invitation.previewNote", equals: text, in: app)
        openInvitation(in: app)
        XCTAssertEqual(invitationField("note", in: app).value as? String, text)
        replaceInvitationTitle(with: "Unser Kino", in: app)
        finishInvitation(apply: true, in: app)
        assertInvitationTitle("Unser Kino", in: app)
        assertUnpublished(in: app)
        returnToCalendar(in: app)
        nextMonths(["November 2030"], in: app)
        tapForm("calendar.day.2030-11-01", in: app)
        startReview(count: 3, title: "Unser Kino", in: app)
        openInvitation(in: app)
        let reset = app.buttons["movieNight.poll.invitation.reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        reset.tap()
        XCTAssertEqual(invitationField("title", in: app).value as? String, "Nächster Filmabend")
        finishInvitation(apply: true, in: app)
        assertInvitationTitle("Nächster Filmabend", in: app)
        waitLabel("movieNight.poll.invitation.previewNote", equals: text, in: app)
        returnToCalendar(in: app)
        tapForm("calendar.day.2030-11-01", in: app)
        startReview(count: 2, title: "Filmabend im Oktober", in: app)
        waitLabel("movieNight.poll.invitation.previewNote", equals: text, in: app)
        assertUnpublished(in: app)
    }

    func testStoredInvitationOffersNoAutomaticTitleAndKeepsPollCancellationSeparate() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("polls", in: app)
        let row = app.buttons["movieNight.polls.row.\(acceptanceDatePollID)"]
        reveal(row, in: app)
        row.tap()
        let information = app.buttons["movieNight.poll.information"]
        XCTAssertTrue(information.waitForExistence(timeout: 5))
        information.tap()
        let stored = "Zusammenhängender Abnahmeabend"
        assertInvitationTitle(stored, in: app)
        let save = app.buttons["movieNight.poll.info.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        openInvitation(in: app)
        XCTAssertEqual(invitationField("title", in: app).value as? String, stored)
        XCTAssertFalse(pollElement("invitation.reset", in: app).exists)
        let editor = app.scrollViews["movieNight.poll.invitation.editor"]
        editor.buttons["movieNight.poll.invitation.addNote"].tap()
        finishInvitation(apply: true, in: app)
        XCTAssertFalse(save.isEnabled)
        openInvitation(addingNote: true, in: app)
        let note = invitationField("note", in: app)
        note.tap()
        note.typeText("Nur im Editor")
        finishInvitation(apply: false, in: app)
        XCTAssertFalse(save.isEnabled)
        XCTAssertFalse(pollElement("invitation.previewNote", in: app).exists)
        let abort = app.buttons["movieNight.poll.info.cancel-poll"]
        reveal(abort, in: app)
        abort.tap()
        let keep = app.buttons["Weiter bearbeiten"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 5))
        app.buttons["movieNight.poll.info.close"].tap()
        waitLabel("movieNight.poll.detail.title", equals: stored, in: app)
        XCTAssertTrue(information.isEnabled)
    }

    func checkAutumnInvitationAcrossThemes(in app: XCUIApplication) {
        openInvitation(in: app)
        replaceInvitationTitle(with: "Zeitumstell", in: app)
        finishInvitation(apply: true, in: app)
        let heading = app.buttons["movieNight.poll.invitation.edit"]
        exposeInput(heading, in: app)
        let originalPosition = heading.frame.midY
        app.buttons["shell.fixture.night.theme"].tap()
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        assertInvitationTitle("Zeitumstell", in: app)
        XCTAssertTrue(heading.isHittable)
        XCTAssertEqual(heading.frame.midY, originalPosition, accuracy: 3)
        openInvitation(in: app)
        let title = invitationField("title", in: app)
        XCTAssertEqual(title.value as? String, "Zeitumstell")
        title.coordinate(withNormalizedOffset: .init(dx: 0.96, dy: 0.5)).tap()
        title.typeText("ung")
        XCTAssertEqual(title.value as? String, "Zeitumstellung")
        finishInvitation(apply: true, in: app)
        assertInvitationTitle("Zeitumstellung", in: app)
        assertReviewOption("2030-10-27.0230.first", contains: "02:30 Uhr (UTC+02:00)", in: app)
        assertReviewOption("2030-10-27.0230.last", contains: "02:30 Uhr (UTC+01:00)", in: app)
    }
}
