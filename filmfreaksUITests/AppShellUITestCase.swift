import UIKit
import XCTest

class AppShellUITestCase: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    override func setUp() async throws {
        try await super.setUp()
        await MainActor.run {
            // A failed rotation test can leave the simulator in landscape.
            // Set the baseline once, before tests choose their own orientation.
            if XCUIDevice.shared.orientation.isLandscape {
                XCUIDevice.shared.orientation = .portrait
            }
        }
    }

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
        requestNativeTab(title, in: app)
        waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
    }

    /// An editor can defer the transition until the user confirms discarding.
    @MainActor
    func requestNativeTab(_ title: String, in app: XCUIApplication) {
        let tab = app.tabBars.buttons[title]
        if tab.exists, tab.isHittable {
            tab.tap()
        } else {
            // Native sidebarAdaptable may expose its selections as sidebar buttons.
            var button = app.buttons[title].firstMatch
            let cell = app.cells.containing(.staticText, identifier: title).firstMatch
            if (!button.exists || !button.isHittable), cell.exists, cell.isHittable { button = cell }
            if !button.exists || !button.isHittable {
                let sidebar = app.buttons.matching(NSPredicate(
                    format: "identifier == %@ OR label CONTAINS[c] %@ OR label CONTAINS[c] %@",
                    "ToggleSidebar", "Seitenleiste", "Sidebar")).firstMatch
                if sidebar.exists, sidebar.isHittable { sidebar.tap() }
                button = app.buttons[title].firstMatch
                if (!button.exists || !button.isHittable), cell.exists, cell.isHittable { button = cell }
            }
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            XCTAssertTrue(button.isHittable)
            button.tap()
        }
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
        tapFixtureButton("shell.fixture.\(identifier)", strip: "shell.fixture.controls", in: app)
    }

    @MainActor
    func tapFixtureButton(_ identifier: String, strip: String, in app: XCUIApplication) {
        let controls = app.scrollViews[strip]
        XCTAssertTrue(controls.waitForExistence(timeout: 5))
        let button = controls.buttons[identifier]
        let viewport = controls.frame.intersection(app.windows.firstMatch.frame)
        guard viewport.width > 44, viewport.height > 0 else {
            XCTFail("Testleiste liegt außerhalb des Fensters.")
            return
        }
        let origin = controls.coordinate(withNormalizedOffset: .zero)
        let center = viewport.midX - controls.frame.minX
        let y = viewport.midY - controls.frame.minY
        // Off-screen buttons can have invalid activation points. Only ask
        // XCTest about hittability once their center has entered the strip.
        var forward = true
        var maximumTravel = viewport.width * 0.60
        var lastOffset: CGFloat?
        for attempt in 0..<25 {
            var travel = maximumTravel
            if button.exists {
                let frame = button.frame
                if !frame.isEmpty {
                    if viewport.contains(CGPoint(x: frame.midX, y: frame.midY)), button.isHittable {
                        button.tap()
                        return
                    }
                    let offset = frame.midX - viewport.midX
                    // A fast flick can carry the button across both edges. A
                    // shorter stroke on reversal converges even with momentum.
                    if let previous = lastOffset, previous * offset < 0 {
                        maximumTravel = max(viewport.width * 0.20, maximumTravel / 2)
                    }
                    lastOffset = offset
                    forward = offset > 0
                    travel = min(maximumTravel, max(24, abs(offset)))
                }
            } else if attempt == 12 {
                // A lazy strip may omit the buttons to the left of the current selection.
                forward = false
            }
            guard attempt < 24 else { break }
            let half = (forward ? travel : -travel) / 2
            let start = origin.withOffset(CGVector(dx: center + half, dy: y))
            let end = origin.withOffset(CGVector(dx: center - half, dy: y))
            start.press(forDuration: 0.1, thenDragTo: end,
                        withVelocity: .slow, thenHoldForDuration: 0.30)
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
        if identifiers[title] == "stats" { revealStatisticsMenuEntry(button, in: app) }
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.navigationBars[navigationTitle].waitForExistence(timeout: 8))
    }

    @MainActor
    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        revealByScrolling(element, in: app, attempts: 12)
    }
}
