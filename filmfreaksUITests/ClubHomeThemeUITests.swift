import XCTest
import UIKit

final class ClubHomeThemeUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testPresetRoundTripKeepsNightTaskAndDashboardIdentity() throws {
        let app = launchCinema()
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        let slots = try slotIdentities(in: app)
        let next = app.buttons["shell.club.next-night"]
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        let label = next.label
        XCTAssertEqual(app.staticTexts.matching(identifier: "shell.club.night-heading").count, 1)
        for part in ["Ein langer Filmvorschlag aus dem Backlog", "Geplant", "19. Oktober", "2030", "12:00",
                     "2 dabei · 0 abgesagt · 0 offen", "Du hast zugesagt", "Filmabend öffnen"] {
            XCTAssertTrue(label.contains(part), part)
        }
        checkSingleHeader(in: app)
        sampleState("baseline", in: app)
        saveComparison("redCarpet", scene: "Club", in: app)
        for style in ["driveIn", "redCarpet"] {
            switchTo(style, in: app)
            XCTAssertEqual(try slotIdentities(in: app), slots)
            XCTAssertEqual(app.buttons.matching(identifier: "shell.club.next-night").count, 1)
            XCTAssertEqual(next.label, label)
            checkSingleHeader(in: app)
            waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)
            waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
            sampleState("same-\(style)", in: app)
            if style == "driveIn" { saveComparison(style, scene: "Club", in: app) }
        }

        tapClub("next-night", in: app)
        verifyNight(in: app)
        switchTo("driveIn", in: app)
        verifyNight(in: app)
        closeMovieNight(in: app)
        waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)
        verifyTheme("driveIn", in: app)
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        XCTAssertEqual(next.label, label)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    @MainActor
    func testAccessibleProposalWithCorruptPosterKeepsCalendarAndNightActions() throws {
        let app = launchCinema(scenario: "proposed", artwork: "corrupt", extra: [
            "-club-home-large-text", "-club-home-reduce-motion", "-club-home-reduce-transparency",
            "-club-home-increase-contrast"
        ])
        app.buttons["shell.fixture.club.layout.narrow"].tap()
        waitForColumns(false, in: app)
        waitForColumns(false, section: "year", in: app)
        waitLabel("shell.fixture.artwork.state", equals: "failure", in: app)
        let slots = try slotIdentities(in: app)
        // On a short display the poster and the action are in different viewports.
        saveComparison("redCarpet", scene: "Schmal-AX3-Kontrast-Posterfehler", in: app)
        switchTo("driveIn", in: app)
        saveComparison("driveIn", scene: "Schmal-AX3-Kontrast-Posterfehler", in: app)
        for style in ["driveIn", "redCarpet"] {
            if style == "redCarpet" { switchTo(style, in: app) }
            XCTAssertEqual(try slotIdentities(in: app), slots)
            XCTAssertLessThanOrEqual(try sample("dashboard", in: app).width, 351)
            waitLabel("shell.fixture.artwork.state", equals: "failure", in: app)
            let next = app.buttons["shell.club.next-night"]
            reveal(next, in: app)
            XCTAssertGreaterThanOrEqual(next.frame.height, 44)
            XCTAssertLessThanOrEqual(next.frame.width, 351)
            for part in ["Vorschlag", "Ein langer Filmvorschlag aus dem Backlog", "Du hast zugesagt"] {
                XCTAssertTrue(next.label.contains(part), part)
            }
            saveComparison(style, scene: "Schmal-AX3-Kontrast-Aktion", in: app)
        }
        tapClub("next-night", in: app)
        verifyNight(in: app)
        closeMovieNight(in: app)
        tapClub("calendar", in: app)
        XCTAssertTrue(app.navigationBars["Kalender"].waitForExistence(timeout: 8))
    }

    @MainActor
    func testMissingPosterBegunNightAndNoFilmRemainOperable() {
        let app = launchCinema(scenario: "night-started", artwork: "missing")
        waitLabel("shell.fixture.artwork.state", equals: "empty", in: app)
        let night = app.buttons["shell.club.next-night"]
        XCTAssertTrue(night.waitForExistence(timeout: 8))
        XCTAssertTrue(night.label.contains("Beginn ist erreicht"))
        let label = night.label
        sampleState("baseline", in: app)
        saveComparison("redCarpet", scene: "Begonnen-OhnePoster", in: app)
        switchTo("driveIn", in: app)
        XCTAssertEqual(night.label, label)
        sampleState("same-driveIn", in: app)
        saveComparison("driveIn", scene: "Begonnen-OhnePoster", in: app)
        tapClub("next-night", in: app)
        verifyNight(in: app)
        closeMovieNight(in: app)
        app.terminate()

        let open = launchCinema(scenario: "no-film", style: "driveIn")
        let action = open.buttons["shell.club.next-night"]
        XCTAssertTrue(action.waitForExistence(timeout: 8))
        XCTAssertTrue(action.label.contains("Der Film ist noch offen"))
        switchTo("redCarpet", in: open)
        tapClub("next-night", in: open)
        verifyNight(in: open)
    }
}
