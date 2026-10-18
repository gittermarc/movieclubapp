import XCTest

final class ClubHomeVisualProgressUITests: ClubHomeUITestCase {
    @MainActor
    func testSuggestedExplicitExceededInvalidAndUndatedYearsHaveDistinctCopy() {
        let cases = [("full", "shell.club.goal-explicit", "7 von 12 Filmen"),
                     ("goal-suggested", "shell.club.goal-suggested", "Zielvorschlag: 50 Filme"),
                     ("goal-exceeded", "shell.club.goal-explicit", "7 von 3 Filmen"),
                     ("goal-invalid", "shell.club.goal-invalid", "kein gültiges Jahresziel")]
        for (scenario, identifier, copy) in cases {
            let app = launchClub(scenario: scenario)
            let summary = app.staticTexts[identifier]
            reveal(summary, in: app)
            XCTAssertTrue(summary.label.contains(copy))
            tapClub("yearly-goal", in: app)
            XCTAssertTrue(app.navigationBars["Ziele"].waitForExistence(timeout: 5))
            app.terminate()
        }
        let undated = launchClub(scenario: "undated")
        reveal(undated.staticTexts["Für eure gesehenen Filme fehlt noch das Sehdatum. Damit lassen sie sich keinem Filmjahr zuordnen."], in: undated)
        XCTAssertFalse(undated.staticTexts["shell.club.goal-explicit"].exists)
    }

    @MainActor
    func testScrollingVisualHomeDoesNotWriteRatingsDraftsGoalsOrReadMarkers() {
        let app = launchClub(arguments: ["-club-home-artwork", "success", "-club-home-avatars", "success"])
        fixtureAction("club.read-baseline", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "baseline", in: app)
        reveal(app.buttons["shell.club.yearly-goal"], in: app)
        fixtureAction("club.read-compare", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "unchanged", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.activity-preview.")).count, 3)
    }
}
