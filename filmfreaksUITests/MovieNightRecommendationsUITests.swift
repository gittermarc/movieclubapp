import Foundation
import XCTest

/// This Club fixture starts in group A, without Discovery. The proposer can
/// edit the evening, but only the other member has accepted the invitation.
final class MovieNightRecommendationsUITests: MovieNightCompletionUITestCase {
    private let newer = "09000000-0000-4000-8000-000000000221"
    private let preferred = "09000000-0000-4000-8000-000000000222"
    private let pollRow = "movieNight.filmPoll.create.candidate."
    private let editRow = "movieNight.edit.movie."

    @MainActor
    func testPollOrderPreservesTheSelectedPreview() {
        let app = openForm("movieNight.filmPoll.open")
        verifyFilmInvitation(in: app)
        tap("movieNight.filmPoll.create.confirmTarget", on: .poll, in: app)
        enableOrder(row: pollRow, on: .poll, in: app)
        tap(pollRow + preferred, on: .poll, in: app)
        tap(pollRow + newer, on: .poll, in: app)
        assertPreview(in: app)

        changeOrder(on: .poll, in: app)
        assertFirst(newer, row: pollRow, on: .poll, in: app)
        assertPreview(in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    @MainActor
    func testEditOrderReturnsTheChosenMovieIDToTheDraft() {
        let app = openForm("movieNight.edit.open")
        tap("movieNight.edit.choose-movie", on: .edit, in: app)
        enableOrder(row: editRow, on: .picker, in: app)
        tap(editRow + preferred, on: .picker, in: app)

        XCTAssertTrue(app.navigationBars["Filmabend bearbeiten"].waitForExistence(timeout: 5))
        waitLabel("movieNight.edit.draftMovieID", equals: preferred, in: app)
        let save = app.buttons["movieNight.edit.save"]
        checkNightFooter(save, in: app)
        XCTAssertTrue(save.isEnabled)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    @MainActor
    private func openForm(_ action: String) -> XCUIApplication {
        let app = launchAdaptiveClub(scenario: "night-recommendations", arguments: ["-shell-ui-night-viewport"])
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        openNarrowNight(in: app)
        tap(action, on: .detail, in: app)
        return app
    }

    @MainActor
    private func tap(_ id: String, on route: MovieNightViewport, in app: XCUIApplication) {
        let button = app.buttons[id]
        revealNightAction(button, on: route, in: app)
        XCTAssertTrue(button.isEnabled, id)
        button.tap()
    }

    @MainActor
    private func enableOrder(row: String, on route: MovieNightViewport, in app: XCUIApplication) {
        assertFirst(newer, row: row, on: route, in: app)
        changeOrder(on: route, in: app)
        let status = app.staticTexts["movieNight.recommendations.status"]
        let singleGuest = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", "1 gültige Zusage"), object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [singleGuest], timeout: 5), .completed)
        assertFirst(preferred, row: row, on: route, in: app)
        let reason = app.staticTexts["movieNight.recommendations.reason." + preferred]
        XCTAssertTrue(reason.waitForExistence(timeout: 5))
        XCTAssertFalse(reason.label.isEmpty)
        XCTAssertFalse(reason.label.contains("Shell-Profil"))
    }

    @MainActor
    private func changeOrder(on route: MovieNightViewport, in app: XCUIApplication) {
        let query = NSPredicate(format: "identifier == %@ OR label == %@",
                                "movieNight.recommendations.toggle", "Für diesen Filmabend")
        let control = app.switches.matching(query).firstMatch
        revealNightAction(control, on: route, in: app)
        // A SwiftUI List can expose the row as a switch wrapping a native switch.
        let leaf = control.switches.count == 1 ? control.switches.firstMatch : control
        XCTAssertTrue(leaf.isEnabled)
        XCTAssertTrue(leaf.isHittable)
        leaf.tap()
    }

    @MainActor
    private func assertFirst(_ id: String, row: String, on route: MovieNightViewport, in app: XCUIApplication) {
        revealNightAction(app.buttons[row + id], on: route, in: app)
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", row)).firstMatch
        let expected = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "identifier == %@", row + id), object: first)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed,
                       "Als erste Film-ID in \(route) wird \(id) erwartet.")
    }

    @MainActor
    private func verifyFilmInvitation(in app: XCUIApplication) {
        // The recommendation fixture proposes 19 October at noon in its UTC calendar.
        let suggestion = "Filmwahl am 19. Oktober"
        assertInvitationTitle(suggestion, in: app)
        waitLabel("movieNight.filmPoll.create.preview.title", equals: suggestion, in: app)
        openInvitation(addingNote: true, in: app)
        let note = invitationField("note", in: app)
        note.tap()
        note.typeText("Für die ganze Runde")
        finishInvitation(apply: true, in: app)
        openInvitation(in: app)
        replaceInvitationTitle(with: "Unsere Filmwahl", in: app)
        finishInvitation(apply: true, in: app)
        assertInvitationTitle("Unsere Filmwahl", in: app)
        XCTAssertFalse(app.scrollViews["movieNight.poll.review.form"].exists)
    }

    @MainActor
    private func assertPreview(in app: XCUIApplication) {
        let prefix = "movieNight.filmPoll.create.preview."
        let first = app.staticTexts[prefix + preferred]
        let second = app.staticTexts[prefix + newer]
        revealNightAction(first, on: .poll, in: app)
        waitLabel(prefix + "title", equals: "Unsere Filmwahl", in: app)
        waitLabel(prefix + "note", equals: "Für die ganze Runde", in: app)
        waitLabel(prefix + preferred, equals: "Helle Nacht (2024)", in: app)
        waitLabel(prefix + newer, equals: "Am Kanal (2025)", in: app)
        XCTAssertLessThan(first.frame.minY, second.frame.minY)
        let publish = app.buttons["movieNight.filmPoll.create.publish"]
        XCTAssertTrue(publish.exists)
        XCTAssertFalse(publish.isEnabled)
    }
}
