import XCTest

extension ClubHomeThemeUITests {
    @MainActor
    func testEmptyUnavailableAndRefreshingClubKeepTheirOwnStates() {
        let empty = launchCinema(scenario: "no-night")
        let plan = empty.buttons["shell.club.plan-night"]
        for style in ["redCarpet", "driveIn"] {
            if style == "driveIn" { switchTo(style, in: empty) }
            reveal(plan, in: empty)
            XCTAssertTrue(plan.isEnabled)
            XCTAssertFalse(empty.buttons["shell.club.next-night"].exists)
            saveComparison(style, scene: "KeinTermin", in: empty)
        }
        plan.tap()
        XCTAssertTrue(empty.navigationBars["Kalender"].waitForExistence(timeout: 8))
        empty.terminate()

        for (scenario, marker) in [("unavailable", "refresh-message"), ("refreshing", "loading")] {
            let app = launchCinema(scenario: scenario)
            let message = app.descendants(matching: .any).matching(identifier: "shell.club.\(marker)").firstMatch
            for style in ["redCarpet", "driveIn"] {
                if style == "driveIn" { switchTo(style, in: app) }
                XCTAssertTrue(message.waitForExistence(timeout: 8))
                if scenario == "unavailable" {
                    XCTAssertTrue(app.staticTexts["shell.club.ratings-unavailable"].waitForExistence(timeout: 8))
                    XCTAssertFalse(app.staticTexts["shell.club.ratings-complete"].exists)
                } else {
                    let action = app.buttons["shell.club.next-night"]
                    XCTAssertTrue(action.waitForExistence(timeout: 8))
                    XCTAssertTrue(action.isEnabled)
                }
                waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
            }
            app.terminate()
        }

        let onboarding = launchCinema(scenario: "theme-onboarding")
        let checklist = onboarding.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Quick Start")).firstMatch
        reveal(checklist, in: onboarding)
        let step = onboarding.staticTexts["Erste Bewertung abgeben"]
        XCTAssertTrue(step.waitForExistence(timeout: 8))
        checklist.tap()
        XCTAssertTrue(step.waitForNonExistence(timeout: 8))
        switchTo("driveIn", in: onboarding)
        XCTAssertFalse(step.exists)
        checklist.tap()
        XCTAssertTrue(step.waitForExistence(timeout: 8))
    }
}
