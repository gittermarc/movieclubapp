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
            "-club-home-large-text", "-club-home-reduce-motion", "-club-home-reduce-transparency",
            "-club-home-increase-contrast", "-club-home-display", "compact-plain"
        ])
        openCompletion(in: app)
        let confirm = app.buttons["movieNight.completion.confirm"]
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            reveal(confirm, in: app)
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
        app.navigationBars["Filmabend"].swipeDown()
        let keep = app.buttons["Weiter bearbeiten"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.tap()
        XCTAssertTrue(app.buttons["movieNight.completion.confirm"].exists)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
    }
}
