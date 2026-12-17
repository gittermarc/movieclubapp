import XCTest
import UIKit

final class MovieNightCompletionRatingUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testOldCalendarEventCanBeCompletedAfterItsHomeFocusExpired() throws {
        let app = launchAdaptiveClub(scenario: "night-completion-old", arguments: ["-club-home-large-text"])
        app.buttons["shell.fixture.completion.calendar"].tap()
        let previous = app.buttons["movieNight.calendar.previous"]
        reveal(previous, in: app)
        previous.tap()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2030, month: 10, day: 18, hour: 23, minute: 30)))
        let old = start.addingTimeInterval(-45 * 86_400)
        let day = Calendar.current.startOfDay(for: old)
        let selectDay = app.buttons["movieNight.calendar.day.\(day.timeIntervalSince1970)"]
        reveal(selectDay, in: app)
        selectDay.tap()
        let row = app.buttons["movieNight.calendar.event.\(nextNightID)"]
        reveal(row, in: app)
        row.tap()
        let open = app.buttons["movieNight.completion.open"]
        reveal(open, in: app)
        open.tap()
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.actual", equals: completionBacklogID, in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testCalendarDismissesItsRealDetailSheetBeforeOpeningTheExistingEditor() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app, calendar: true)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        let rate = app.buttons["movieNight.completion.rate"]
        reveal(rate, in: app)
        rate.tap()
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Lokaler Backlogfilm")
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        XCTAssertFalse(app.buttons["movieNight.completion.rate"].exists)
        waitLabel("shell.fixture.detailInstanceCount", equals: "0", in: app)
        assertNoAutomaticWork(in: app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Kalender"].exists)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testEmbeddedCompletionOpensOneExistingEditorWithoutSwitchingTabsOrSaving() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        let rate = app.buttons["movieNight.completion.rate"]
        reveal(rate, in: app)
        rate.tap()
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Lokaler Backlogfilm")
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        assertNoAutomaticWork(in: app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Filmabend"].exists)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testMissingProfileUsesTheExistingMemberSelectionInsideTheRatingHost() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        fixtureAction("club.no-profile", in: app)
        let rate = app.buttons["movieNight.completion.rate"]
        reveal(rate, in: app)
        XCTAssertTrue(rate.isEnabled)
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        let members = app.buttons["rating.member.open"]
        reveal(members, in: app)
        members.tap()
        let member = app.buttons["rating.member.select.322334E4-7671-4443-B50B-D159BEE8EC05"]
        XCTAssertTrue(member.waitForExistence(timeout: 5))
        member.tap()
        XCTAssertTrue(app.textViews["rating.editor.comment"].waitForExistence(timeout: 5))
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testNarrowLargeTextCompletionGrowsWithoutExtraReads() {
        let app = launchAdaptiveClub(scenario: "night-completion", arguments: [
            "-shell-ui-night-viewport", "-club-home-large-text", "-club-home-reduce-motion", "-club-home-reduce-transparency",
            "-club-home-increase-contrast", "-club-home-display", "compact-plain"
        ])
        openNarrowNight(in: app)
        let open = app.buttons["movieNight.completion.open"]
        revealNightAction(open, on: .detail, in: app)
        XCTAssertTrue(open.isEnabled)
        open.tap()
        XCTAssertTrue(app.buttons["movieNight.completion.cancel"].waitForExistence(timeout: 5))
        let confirm = app.buttons["movieNight.completion.confirm"]
        defer { XCUIDevice.shared.orientation = .portrait }
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            // The confirmation is pinned below the form in every orientation.
            checkNightFooter(confirm, in: app)
            XCTAssertTrue(confirm.isEnabled)
            XCTAssertGreaterThanOrEqual(confirm.frame.height, 44)
            XCTAssertLessThanOrEqual(confirm.frame.maxX, app.windows.firstMatch.frame.maxX + 1)
        }
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testInteractiveCalendarDismissalProtectsChangedInputs() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app, calendar: true)
        let without = app.buttons["movieNight.completion.without"]
        reveal(without, in: app)
        without.tap()
        let choice = app.staticTexts["movieNight.completion.without-selected"]
        XCTAssertTrue(choice.exists)
        // Start on the sheet's title, but measure the drag against its form.
        // A swipe confined to the inline navigation bar can be too short.
        let bar = app.navigationBars["Filmabend"]
        let form = app.scrollViews["movieNight.completion.form"]
        let start = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
        let keep = app.buttons["Weiter bearbeiten"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5),
                      "Kalender nach Ziehen · Formular=\(form.exists) Auswahl=\(choice.exists) Dialog=\(app.alerts.firstMatch.exists) Detail=\(bar.exists)")
        XCTAssertTrue(app.buttons["Eingaben verwerfen"].exists)
        keep.tap()
        XCTAssertTrue(app.buttons["movieNight.completion.confirm"].exists)
        XCTAssertTrue(choice.exists)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
    }
}
