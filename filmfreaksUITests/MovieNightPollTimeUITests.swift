import Foundation
import XCTest

/// The isolated acceptance clock starts on 18 October 2030. The dates here
/// are future transitions for that clock, even after the host year changes.
final class MovieNightPollTimeUITests: AcceptanceJourneyUITestCase {
    @MainActor
    func testFreshEditorClosesDirectlyAndSpringGapRequiresCorrection() {
        let app = launchAcceptance(phase: "planning")
        acceptanceAction("polls", in: app)
        openDateForm(in: app)
        let close = app.buttons["movieNight.poll.create.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.buttons["movieNight.polls.create"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Eingaben verwerfen"].exists)

        openDateForm(in: app)
        enterField("movieNight.poll.option.1.date", text: "30.03.2031", in: app)
        enterField("movieNight.poll.option.1.time", text: "02:30", in: app)
        let issue = app.staticTexts["movieNight.poll.option.1.issue"]
        exposeInput(issue, in: app)
        XCTAssertTrue(issue.label.contains("andere Uhrzeit"))
        XCTAssertFalse(app.descendants(matching: .any)["movieNight.poll.option.1.preview"].exists)
        XCTAssertFalse(app.buttons["movieNight.poll.option.1.occurrence.first"].exists)
        XCTAssertFalse(app.buttons["movieNight.poll.create.save"].isEnabled)
        XCTAssertEqual(app.textFields["movieNight.poll.option.1.time"].value as? String, "02:30")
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
        let title = "Zeitumstellung"
        enterField("movieNight.poll.create.title", text: title, in: app)
        enterField("movieNight.poll.option.1.date", text: "27.10.2030", in: app)
        enterField("movieNight.poll.option.1.time", text: "02:30", in: app)
        chooseOccurrence("first", row: 1, offset: "UTC+02:00", in: app)
        let first = app.descendants(matching: .any).matching(identifier: "movieNight.poll.option.1.preview").firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(first.label.contains("Sonntag, 27.10.2030, 02:30 Uhr (UTC+02:00)"))
        XCTAssertTrue(first.label.contains("Bei dir: Sonntag, 27.10.2030, 00:30 Uhr"))
        keepPollScreen("Red Carpet · Erste Ortszeit", in: app)

        enterField("movieNight.poll.option.2.date", text: "27.10.2030", in: app)
        let time = enterField("movieNight.poll.option.2.time", text: "02:3", in: app)
        app.buttons["shell.fixture.night.theme"].tap()
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        // No tap or scroll between the theme switch and continuing the edit.
        XCTAssertTrue(time.isHittable)
        XCTAssertEqual(time.value as? String, "02:3")
        time.typeText("0")
        XCTAssertEqual(time.value as? String, "02:30")
        let save = app.buttons["movieNight.poll.create.save"]
        XCTAssertFalse(save.isEnabled)
        chooseOccurrence("first", row: 2, offset: "UTC+02:00", in: app)
        XCTAssertFalse(save.isEnabled, "Eine doppelte UTC-Minute darf nicht veröffentlicht werden.")
        chooseOccurrence("last", row: 2, offset: "UTC+01:00", in: app)
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: true, timeout: 5))

        // Even editing back to the same wall time requires another explicit choice.
        exposeInput(time, in: app, forward: false)
        time.tap()
        time.typeText("0")
        let last = app.buttons["movieNight.poll.option.2.occurrence.last"]
        XCTAssertTrue(last.waitForNonExistence(timeout: 5))
        time.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertEqual(time.value as? String, "02:30")
        exposeInput(last, in: app)
        XCTAssertFalse(last.isSelected)
        XCTAssertFalse(save.isEnabled)
        chooseOccurrence("last", row: 2, offset: "UTC+01:00", in: app)
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        assertPinnedAction(save, in: app)
        keepPollScreen("Drive-In · Zweite Ortszeit", in: app)
        save.tap()
        XCTAssertTrue(save.wait(for: \.label, toEqual: "Fertig", timeout: 8))
        save.tap()
        XCTAssertTrue(app.scrollViews["movieNight.polls.list"].waitForExistence(timeout: 5))

        let match = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                              "movieNight.polls.row.", title)
        let row = app.buttons.matching(match).firstMatch
        reveal(row, in: app)
        XCTAssertEqual(app.buttons.matching(match).count, 1)
        row.tap()
        XCTAssertTrue(app.navigationBars["Terminabstimmung"].waitForExistence(timeout: 5))
        for offset in ["UTC+02:00", "UTC+01:00"] {
            let label = "Sonntag, 27.10.2030, 02:30 Uhr (\(offset))"
            let answer = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@",
                                     "movieNight.poll.answer.", label)
            let menu = app.descendants(matching: .any).matching(answer).firstMatch
            reveal(menu, in: app)
            XCTAssertTrue(menu.isEnabled)
            XCTAssertGreaterThanOrEqual(menu.frame.height, 44)
        }
        // The film-selection fixture entered with an existing event.
        acceptanceStatus("eventCount", equals: "1", in: app)
    }

    @MainActor
    private func keepPollScreen(_ title: String, in app: XCUIApplication) {
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = title
        capture.lifetime = .keepAlways
        add(capture)
    }
}
