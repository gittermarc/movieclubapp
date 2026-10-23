import XCTest

final class MovieNightPlanningResponseUITests: ClubHomeUITestCase {
    @MainActor
    func testExplicitAnswerUsesTheExistingHomeDetailsAndSurvivesRestart() {
        let app = launchClub()
        tapClub("pending.\(firstPendingNightID)", in: app)
        let accept = app.buttons["Dabei"]
        XCTAssertTrue(accept.waitForExistence(timeout: 8))
        reveal(accept, in: app)
        accept.tap()
        waitLabel("movieNight.planning.feedback", equals: "Gespeichert.", in: app)
        closeMovieNight(in: app)
        XCTAssertTrue(app.buttons["shell.club.pending.\(firstPendingNightID)"].waitForNonExistence(timeout: 8))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["shell.club.pending.\(firstPendingNightID)"].exists)
    }

    @MainActor
    func testRepeatingTheSameBoundDecisionShowsNoChange() {
        let app = launchClub()
        tapClub("pending.\(firstPendingNightID)", in: app)
        let accept = app.buttons["Dabei"]
        XCTAssertTrue(accept.waitForExistence(timeout: 8))
        reveal(accept, in: app)
        accept.tap()
        waitLabel("movieNight.planning.feedback", equals: "Gespeichert.", in: app)
        accept.tap()
        waitLabel("movieNight.planning.feedback", equals: "Keine Änderung.", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].exists)
    }
}
