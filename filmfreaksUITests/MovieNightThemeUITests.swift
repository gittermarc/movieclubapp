import XCTest

/// All routes use the live views inside a new, isolated shell session.
final class MovieNightThemeUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testCalendarOpensTheRightNightAndSavesOneAnswerAtMaximumText() {
        for style in ["redCarpet", "driveIn"] {
            let app = launchNightPlanning(style, arguments: [
                "-planning-large-text", "-planning-reduce-motion",
                "-planning-reduce-transparency", "-planning-increase-contrast"
            ])
            openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
            tapFixtureButton("shell.fixture.planning.narrow", strip: "shell.fixture.planning.controls", in: app)
            let scroll = app.scrollViews["movieNight.calendar.scroll"]
            let agenda = app.descendants(matching: .any).matching(identifier: "movieNight.calendar.agenda").firstMatch
            XCTAssertTrue(agenda.waitForExistence(timeout: 5))
            let event = app.buttons["movieNight.calendar.event.7F000000-0000-4000-8000-000000000001"]
            exposePlanning(event, section: "calendar", in: app)
            XCTAssertGreaterThan(scroll.frame.width, 0)
            XCTAssertLessThanOrEqual(scroll.frame.width, 321)
            captureNight(style, "Kalender-320-AX5", in: app)
            event.tap()
            let accept = app.buttons["Dabei"]
            revealNightAction(accept, on: .detail, in: app)
            let detail = app.scrollViews["movieNight.detail.scroll"]
            XCTAssertTrue(detail.staticTexts["Lokaler Filmabend 1 mit vollständiger Beschriftung"].exists)
            XCTAssertTrue(accept.isEnabled)
            XCTAssertGreaterThanOrEqual(accept.frame.height, 44)
            accept.tap()
            waitLabel("movieNight.planning.feedback", equals: "Gespeichert.", in: app)
            revealNightAction(accept, on: .detail, in: app)
            captureNight(style, "Antwort-AX5", in: app)
            closeMovieNight(in: app)

            let day = app.buttons["movieNight.calendar.dayPicker"]
            exposePlanning(day, section: "calendar", forward: false, in: app)
            day.tap()
            let first = app.buttons["movieNight.calendar.dayOption.1"]
            XCTAssertTrue(first.waitForExistence(timeout: 5))
            first.tap()
            XCTAssertTrue(event.waitForNonExistence(timeout: 5))
            let empty = scroll.staticTexts["Keine Filmabende"]
            exposePlanning(empty, section: "calendar", in: app)
            captureNight(style, "Leerer-Tag-320-AX5", in: app)
            let selected = day.value as? String
            XCTAssertFalse(selected?.isEmpty ?? true)
            switchNightTheme(from: style, in: app)
            XCTAssertEqual(day.value as? String, selected)
            XCTAssertTrue(empty.exists)
            XCTAssertFalse(event.exists)
        }
    }

    @MainActor
    func testRouletteKeepsItsSingleWinnerUntilTheExplicitProposal() {
        for style in ["redCarpet", "driveIn"] {
            let app = launchNightPlanning(style, arguments: ["-planning-single-candidate", "-planning-reduce-motion"])
            openGlobalDestination("Roulette", navigationTitle: "Filmroulette", in: app)
            let spin = app.buttons["movieNight.roulette.spin"]
            exposePlanning(spin, section: "roulette", in: app)
            spin.tap()
            let winner = app.staticTexts["movieNight.roulette.result.title"]
            let title = "Lokaler Planungsfilm 1 – Ein sehr langer Filmtitel für schmale Fenster und große Schrift"
            XCTAssertTrue(winner.waitForExistence(timeout: 8))
            XCTAssertEqual(winner.label, title)
            let propose = app.buttons["movieNight.roulette.propose"]
            exposePlanning(propose, section: "roulette", in: app)
            captureNight(style, "Roulette", in: app)
            switchNightTheme(from: style, in: app)
            XCTAssertEqual(winner.label, title)
            XCTAssertFalse(app.navigationBars["Filmabend vorschlagen"].exists)
            exposePlanning(propose, section: "roulette", in: app)
            propose.tap()
            XCTAssertTrue(app.navigationBars["Filmabend vorschlagen"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Filmauswahl entfernen"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts[title].firstMatch.exists)
            captureNight(otherNightTheme(style), "Vorschlag", in: app)
        }
    }

    @MainActor
    func testInterruptedCompletionRetainsLockedInputsAndHandsOffOneEditor() {
        for style in ["redCarpet", "driveIn"] {
            let app = launchClub(scenario: "night-completion-retry", arguments: ["-shell-ui-night-theme", style])
            expectNightTheme(style, in: app)
            openCompletion(in: app)
            confirmCompletion(in: app)
            let confirm = app.buttons["movieNight.completion.confirm"]
            let retry = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "label == %@ AND enabled == true", "Abschluss fortsetzen"), object: confirm)
            XCTAssertEqual(XCTWaiter.wait(for: [retry], timeout: 8), .completed)
            let operation = app.staticTexts["shell.fixture.completion.operation"].label
            XCTAssertNotEqual(operation, "none")
            let location = app.descendants(matching: .any).matching(identifier: "movieNight.completion.location").firstMatch
            XCTAssertTrue(location.exists)
            XCTAssertFalse(location.isEnabled)
            captureNight(style, "Abschluss-Fehler", in: app)
            switchNightTheme(from: style, in: app)
            XCTAssertTrue(location.exists)
            XCTAssertFalse(location.isEnabled)
            XCTAssertEqual(confirm.label, "Abschluss fortsetzen")
            waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
            waitLabel("shell.fixture.completion.operation", equals: operation, in: app)
            confirmCompletion(in: app)
            waitForCompletion(in: app)
            waitLabel("shell.fixture.completion.saved", equals: operation, in: app)
            let rate = app.buttons["movieNight.completion.rate"]
            reveal(rate, in: app)
            captureNight(otherNightTheme(style), "Abschluss", in: app)
            rate.tap()
            let close = app.buttons["rating.editor.close"]
            XCTAssertTrue(close.waitForExistence(timeout: 5))
            XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
            XCTAssertEqual(app.staticTexts["rating.flow.movieTitle"].label, "Lokaler Backlogfilm")
            assertNoAutomaticWork(in: app)
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 5))
            XCTAssertTrue(app.navigationBars["Filmabend"].exists)
            assertNoAutomaticWork(in: app)
        }
    }
}
