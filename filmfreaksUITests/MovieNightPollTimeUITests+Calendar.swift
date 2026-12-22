import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func exerciseAdditionalTime(in app: XCUIApplication) {
        openTime("2031-01-03.1900", in: app)
        tapTime("preset.2015", in: app)
        tapTime("cancel", in: app, dismisses: true)
        assertCount(3, in: app)
        assertSelection("2031-01-03.1900", contains: "Gemeinsame Startzeit", in: app)
        openTime("2031-01-03.1900", in: app)
        tapTime("preset.2015", in: app)
        tapTime("add", in: app, dismisses: true)
        assertCount(4, in: app)
        let day = tapForm("calendar.day.2031-01-03", in: app, forward: false)
        XCTAssertTrue((day.value as? String)?.contains("2 Zeiten") == true)
        assertCount(4, in: app)
        let extra = assertSelection("2031-01-03.2015", contains: "Einzelzeit", in: app)
        let original = assertSelection("2031-01-03.1900", contains: "Gemeinsame Startzeit", in: app)
        XCTAssertLessThan(original.frame.minY, extra.frame.minY)

        // A shared time must never silently merge with an independent one.
        openTime("2031-01-03.2015", in: app)
        tapTime("preset.1930", in: app)
        tapTime("change", in: app, dismisses: true)
        tapForm("shared.1930", in: app, forward: false)
        let issue = pollElement("calendar.issue.2031-01-03", in: app)
        XCTAssertTrue(issue.waitForExistence(timeout: 5))
        XCTAssertTrue(issue.label.contains("schon ausgewählt"), issue.label)
        XCTAssertTrue(app.buttons["movieNight.poll.shared.1900"].isSelected)
        assertCount(4, in: app)
        assertSelection("2031-01-03.1900", contains: "Gemeinsame Startzeit", in: app)
        assertSelection("2031-01-03.1930", contains: "Einzelzeit", in: app)
        assertSelection("2031-01-17.1900", contains: "Gemeinsame Startzeit", in: app)
        tapForm("selection.remove.2031-01-03.1930", in: app)
        assertCount(3, in: app)
        XCTAssertTrue(day.isSelected)
        XCTAssertTrue(issue.waitForNonExistence(timeout: 5))
    }

    func exerciseNarrowCalendar(in app: XCUIApplication) {
        let strip = "shell.fixture.planning.controls"
        tapFixtureButton("shell.fixture.planning.narrow", strip: strip, in: app)
        let scroll = app.scrollViews["movieNight.poll.create.form"]
        XCTAssertGreaterThan(scroll.frame.width, 0)
        XCTAssertLessThanOrEqual(scroll.frame.width, 321)
        XCTAssertTrue(pollElement("calendar.list", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(pollElement("calendar.grid", in: app).exists)
        let days = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "movieNight.poll.calendar.day."))
        XCTAssertEqual(days.count, 31)
        XCTAssertEqual(Set(days.allElementsBoundByIndex.map { $0.identifier }).count, 31)
        XCTAssertFalse(app.buttons["movieNight.poll.calendar.day.2030-10-17"].isEnabled)
        let today = tapForm("calendar.day.2030-10-18", in: app)
        XCTAssertTrue((today.value as? String)?.contains("Heute") == true)
        XCTAssertTrue(today.isSelected)
        XCTAssertGreaterThanOrEqual(today.frame.minX, scroll.frame.minX - 1)
        XCTAssertLessThanOrEqual(today.frame.maxX, scroll.frame.maxX + 1)
        keepPollScreen("320 pt · AX5 · Heute", in: app)
        assertCount(1, in: app)
        tapForm("calendar.day.2030-10-31", in: app)
        assertCount(2, in: app)
        openTime("2030-10-31.2000", in: app)
        tapTime("preset.1930", in: app)
        tapTime("change", in: app, dismisses: true)
        assertSelection("2030-10-31.1930", contains: "Einzelzeit", in: app)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        startReview(count: 2, title: "Filmabend im Oktober", in: app)
        let row = assertReviewOption("2030-10-31.1930", contains: "Donnerstag, 31.10.2030, 19:30 Uhr", in: app)
        exposeInput(row, in: app)
        keepPollScreen("320 pt · AX5 · Termine prüfen", in: app)
        returnToCalendar(in: app)
        assertSelection("2030-10-31.1930", contains: "Einzelzeit", in: app)
        tapFixtureButton("shell.fixture.planning.wide", strip: strip, in: app)
        XCTAssertTrue(pollElement("calendar.list", in: app).exists)
        tapFixtureButton("shell.fixture.planning.text", strip: strip, in: app)
        if scroll.frame.width >= 390 {
            XCTAssertTrue(pollElement("calendar.grid", in: app).waitForExistence(timeout: 5))
        }
        XCTAssertTrue(today.isSelected)
        assertCount(2, in: app)
        tapForm("calendar.day.2030-10-18", in: app, forward: false)
        XCTAssertFalse(today.isSelected)
        assertCount(1, in: app)
        tapForm("calendar.day.2030-10-31", in: app)
        assertCount(0, in: app)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }
}
