import XCTest

class ClubHomeUITestCase: AppShellUITestCase {
    let missingMovieID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    let nextNightID = "77777777-7777-4777-8777-777777777701"
    let firstPendingNightID = "77777777-7777-4777-8777-777777777702"

    @MainActor
    override func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        // Full titles/dates at accessibility sizes make the dashboard naturally
        // taller. Preserve the same existence/hit assertions over that distance.
        for _ in 0..<40 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }

    @MainActor
    func launchClub(scenario: String = "full", arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-club-home-ui-test", "-club-home-scenario", scenario] + arguments)
    }

    @MainActor
    func tapClub(_ action: String, in app: XCUIApplication) {
        let button = app.buttons["shell.club.\(action)"]
        for _ in 0..<8 {
            if button.exists && button.isHittable { break }
            app.swipeDown()
        }
        reveal(button, in: app)
        button.tap()
    }

    @MainActor
    func returnToClubHome(in app: XCUIApplication) {
        selectTab("Club", rawValue: "club", in: app)
        for _ in 0..<4 {
            if app.buttons["shell.club.next-night"].exists { return }
            let back = app.navigationBars.buttons.element(boundBy: 0)
            guard back.exists, back.isHittable else { break }
            back.tap()
        }
        XCTAssertTrue(app.buttons["shell.club.next-night"].waitForExistence(timeout: 5))
    }

    @MainActor
    func assertUnavailable(in app: XCUIApplication) {
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["shell.navigation.unavailable"].exists)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        app.alerts.firstMatch.buttons.firstMatch.tap()
    }

    @MainActor
    func closeMovieNight(in app: XCUIApplication) {
        let bar = app.navigationBars["Filmabend"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        if bar.buttons["Fertig"].exists {
            bar.buttons["Fertig"].tap()
        } else {
            let back = bar.buttons.element(boundBy: 0)
            XCTAssertTrue(back.exists)
            back.tap()
        }
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
    }
}
