import XCTest

class ClubHomeUITestCase: AppShellUITestCase {
    let missingMovieID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    let nextNightID = "77777777-7777-4777-8777-777777777701"
    let firstPendingNightID = "77777777-7777-4777-8777-777777777702"

    @MainActor
    override func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["shell.tab.club"]
        let isDashboard = scroll.exists && app.navigationBars["Club"].exists
            && !app.navigationBars["Filmabend"].exists
            && !app.sheets.firstMatch.exists && !app.buttons["rating.editor.close"].exists
        revealByScrolling(element, in: app, attempts: 40, scroll: isDashboard ? scroll : nil)
    }

    @MainActor
    func launchClub(scenario: String = "full", arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-club-home-ui-test", "-club-home-scenario", scenario] + arguments)
    }

    @MainActor
    func tapClub(_ action: String, in app: XCUIApplication) {
        let button = app.buttons["shell.club.\(action)"]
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
    func assertUnavailable(_ reason: ShellUnavailableAlert.Reason, in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        let alert = ShellUnavailableAlert(in: app)
        XCTAssertTrue(alert.dialog.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(alert.shows(reason), alert.mismatch(reason), file: file, line: line)
        XCTAssertFalse(app.buttons["rating.editor.close"].exists)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists)
        alert.acknowledge(file: file, line: line)
        // While an alert is covering the app, XCTest may hide the background.
        XCTAssertFalse(app.buttons["rating.editor.close"].exists, file: file, line: line)
        XCTAssertFalse(app.navigationBars["Filmabend"].exists, file: file, line: line)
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
