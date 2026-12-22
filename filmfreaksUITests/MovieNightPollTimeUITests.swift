import Foundation
import XCTest

/// Both existing UI fixtures start on 18 October 2030. The draft tests
/// exercise the January 2027 dates with an independently injected clock.
final class MovieNightPollTimeUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testFreshEditorClosesDirectlyAndSpringGapRequiresCorrection() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        nextMonths(["November 2030"], in: app)
        tapForm("calendar.previous", in: app)
        assertMonth("Oktober 2030", in: app)
        assertCount(0, in: app)
        let close = app.buttons["movieNight.poll.create.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.buttons["movieNight.polls.create"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Eingaben verwerfen"].exists)

        openDateForm(in: app)
        nextMonths(["November 2030", "Dezember 2030", "Januar 2031", "Februar 2031", "März 2031"], in: app)
        tapForm("calendar.day.2031-03-30", in: app)
        openTime("2031-03-30.2000", in: app)
        setTransitionTime(in: app)
        tapTime("change", in: app)
        assertTimeIssue("andere Uhrzeit", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.time.occurrence.first"].exists)
        XCTAssertEqual(timeWheel("hour", in: app).value as? String, "02")
        XCTAssertEqual(timeWheel("minute", in: app).value as? String, "30")
        tapTime("cancel", in: app, dismisses: true)
        assertCount(1, in: app)
        assertSelection("2031-03-30.2000", contains: "Gemeinsame Startzeit", in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.selection.edit.2031-03-30.0230"].exists)
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].isEnabled)
        close.tap()
        let discard = app.buttons["Eingaben verwerfen"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(app.buttons["movieNight.polls.create"].waitForExistence(timeout: 5))
        acceptanceStatus("eventCount", equals: "0", in: app)
    }

    @MainActor
    func testTwoAutumnChoicesSurviveThemeChangeAndAreDistinctAfterPublication() {
        let app = launchShell(arguments: [
            "-abschluss-acceptance", "film-selection", "-shell-ui-night-theme", "redCarpet"
        ])
        waitForAcceptance(in: app)
        waitLabel("shell.fixture.theme.resolved", equals: "redCarpet-dark", in: app)
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        tapForm("calendar.day.2030-10-27", in: app)
        openTime("2030-10-27.2000", in: app)
        setTransitionTime(in: app)
        tapTime("change", in: app)
        chooseOccurrence("first", offset: "UTC+02:00", in: app)
        tapTime("change", in: app, dismisses: true)
        let first = assertSelection("2030-10-27.0230.first",
            contains: "Sonntag, 27.10.2030, 02:30 Uhr (UTC+02:00)", in: app)
        XCTAssertTrue(first.label.contains("Bei dir: Sonntag, 27.10.2030, 00:30 Uhr"))
        exposeInput(first, in: app)
        keepPollScreen("Red Carpet · Erste Ortszeit", in: app)

        let title = enterTitle("Zeitumstell", in: app)
        app.buttons["shell.fixture.night.theme"].tap()
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        // No tap or scroll between changing the theme and completing the title.
        XCTAssertTrue(title.isHittable)
        XCTAssertEqual(title.value as? String, "Zeitumstell")
        title.typeText("ung")
        XCTAssertEqual(title.value as? String, "Zeitumstellung")
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].isEnabled)
        openTime("2030-10-27.0230.first", in: app)
        tapTime("add", in: app)
        chooseOccurrence("first", offset: "UTC+02:00", in: app)
        tapTime("add", in: app)
        assertTimeIssue("schon ausgewählt", in: app)
        chooseOccurrence("last", offset: "UTC+01:00", in: app)

        // Even editing back to the same wall time requires another explicit choice.
        tapTime("preset.1930", in: app)
        let last = app.buttons["movieNight.poll.time.occurrence.last"]
        XCTAssertTrue(last.waitForNonExistence(timeout: 5))
        setTransitionTime(in: app)
        tapTime("add", in: app)
        XCTAssertTrue(last.waitForExistence(timeout: 5))
        XCTAssertFalse(last.isSelected)
        chooseOccurrence("last", offset: "UTC+01:00", in: app)
        tapTime("add", in: app, dismisses: true)
        assertCount(2, in: app)
        let second = assertSelection("2030-10-27.0230.last",
            contains: "Sonntag, 27.10.2030, 02:30 Uhr (UTC+01:00)", in: app)
        XCTAssertTrue(second.label.contains("Bei dir: Sonntag, 27.10.2030, 01:30 Uhr"))
        XCTAssertLessThan(first.frame.minY, second.frame.minY)
        publishAndAnswerAutumnPoll(titled: "Zeitumstellung", in: app)
    }

    @MainActor
    func testThreeFridaysKeepSharedAndIndividualTimesAcrossMonthAndYear() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        nextMonths(["November 2030", "Dezember 2030", "Januar 2031"], in: app)
        for day in ["03", "10", "17"] {
            let button = tapForm("calendar.day.2031-01-\(day)", in: app)
            XCTAssertTrue(button.label.contains("Freitag"))
            XCTAssertTrue(button.isSelected)
            assertSelection("2031-01-\(day).2000", contains: "Gemeinsame Startzeit", in: app)
        }
        assertCount(3, in: app)
        openTime("2031-01-10.2000", in: app)
        tapTime("preset.1930", in: app)
        tapTime("change", in: app, dismisses: true)
        tapForm("shared.1930", in: app, forward: false)
        assertSelection("2031-01-10.1930", contains: "Einzelzeit", in: app)
        tapForm("shared.1900", in: app, forward: false)
        assertSelection("2031-01-03.1900", contains: "Gemeinsame Startzeit", in: app)
        assertSelection("2031-01-10.1930", contains: "Einzelzeit", in: app)
        assertSelection("2031-01-17.1900", contains: "Gemeinsame Startzeit", in: app)
        tapForm("calendar.previous", in: app, forward: false)
        assertMonth("Dezember 2030", in: app)
        assertCount(3, in: app)
        nextMonths(["Januar 2031"], in: app)
        XCTAssertTrue(app.buttons["movieNight.poll.calendar.day.2031-01-10"].isSelected)
        exerciseAdditionalTime(in: app)
        tapForm("shared.other", in: app, forward: false)
        tapTime("preset.2015", in: app)
        tapTime("apply", in: app, dismisses: true)
        assertSelection("2031-01-03.2015", contains: "Gemeinsame Startzeit", in: app)
        assertSelection("2031-01-10.1930", contains: "Einzelzeit", in: app)
        assertSelection("2031-01-17.2015", contains: "Gemeinsame Startzeit", in: app)
        openTime("2031-01-10.1930", in: app)
        tapTime("apply", in: app, dismisses: true)
        assertSelection("2031-01-10.2015", contains: "Gemeinsame Startzeit", in: app)
        for day in ["03", "10", "17"] {
            tapForm("selection.remove.2031-01-\(day).2015", in: app)
        }
        assertCount(0, in: app)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    @MainActor
    func testThirteenthDayShowsCorrectionWithoutChangingTheTwelveSelections() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        for day in 19..<31 {
            tapForm("calendar.day.2030-10-\(day)", in: app)
        }
        assertCount(12, in: app)
        let finalDay = tapForm("calendar.day.2030-10-31", in: app)
        let issue = pollElement("calendar.issue.2030-10-31", in: app)
        XCTAssertTrue(issue.waitForExistence(timeout: 5))
        XCTAssertTrue(issue.label.contains("zwölf"), issue.label)
        XCTAssertFalse(finalDay.isSelected)
        assertCount(12, in: app)
        tapForm("calendar.day.2030-10-30", in: app)
        XCTAssertTrue(issue.waitForNonExistence(timeout: 5))
        assertCount(11, in: app)
        tapForm("calendar.day.2030-10-31", in: app)
        XCTAssertTrue(finalDay.isSelected)
        assertCount(12, in: app)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }

    @MainActor
    func testNarrowAX5ListsEveryDayAndKeepsSelectionWhenResizing() {
        let app = launchShell(arguments: ["-shell-ui-planning", "-shell-ui-calendar-viewport",
            "-planning-large-text", "-planning-reduce-motion", "-planning-reduce-transparency",
            "-planning-increase-contrast"])
        openGlobalDestination("polls", navigationTitle: "Abstimmungen", in: app)
        openDateForm(in: app)
        exerciseNarrowCalendar(in: app)
    }
}
