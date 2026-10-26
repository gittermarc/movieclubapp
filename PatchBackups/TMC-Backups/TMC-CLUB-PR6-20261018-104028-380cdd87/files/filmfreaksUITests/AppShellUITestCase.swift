import XCTest

class AppShellUITestCase: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func launchShell(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-app-shell-ui-test"] + arguments
        app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"] = UUID().uuidString
        app.launch()
        if !arguments.contains("-shell-ui-quickstart") {
            XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        }
        return app
    }

    @MainActor
    func selectTab(_ title: String, rawValue: String, in app: XCUIApplication) {
        let button = app.tabBars.buttons[title]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
    }

    @MainActor
    func waitLabel(_ identifier: String, equals value: String, in app: XCUIApplication,
                   file: StaticString = #filePath, line: UInt = #line) {
        let element = app.staticTexts[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: 5), file: file, line: line)
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 8), .completed, file: file, line: line)
    }

    @MainActor
    func fixtureAction(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons["shell.fixture.\(identifier)"]
        let controls = app.scrollViews["shell.fixture.controls"]
        if button.exists && button.isHittable { button.tap(); return }
        for _ in 0..<6 {
            if app.buttons["shell.fixture.ready"].isHittable { break }
            controls.swipeRight()
        }
        for _ in 0..<8 {
            if button.exists && button.isHittable { button.tap(); return }
            controls.swipeLeft()
        }
        XCTFail("Fixture-Aktion nicht erreichbar: \(identifier)")
    }

    @MainActor
    func openGlobalMenu(in app: XCUIApplication) {
        let button = app.buttons["shell.global.menu"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
    }

    @MainActor
    func openGlobalDestination(_ title: String, navigationTitle: String, in app: XCUIApplication) {
        openGlobalMenu(in: app)
        let identifiers = ["Roulette": "roulette", "Aktivität": "activity", "Kalender": "calendar",
                           "Timeline": "timeline", "Ziele": "goals", "Statistikübersicht": "stats",
                           "Geschmack & Dynamik": "taste"]
        let button = app.buttons["shell.global.\(identifiers[title] ?? title)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.navigationBars[navigationTitle].waitForExistence(timeout: 8))
    }

    @MainActor
    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }
}
