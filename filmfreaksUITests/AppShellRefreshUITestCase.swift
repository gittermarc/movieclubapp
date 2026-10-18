import XCTest
import CoreGraphics

/// Uses the real shell, sheets and app coordinator with manually gated local reads.
class AppShellRefreshUITestCase: AppShellSettingsUITestCase {
    @MainActor
    func launchRefresh(_ scenario: String = "online", arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-shell-ui-app-refresh", scenario] + arguments)
    }

    @MainActor
    func waitForStartupFailure(in app: XCUIApplication) {
        let status = app.staticTexts["shell.fixture.refresh.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        let completed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label IN %@", ["blocked", "failed"]), object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [completed], timeout: 8), .completed)
        waitLabel("shell.fixture.refresh.completedCount", equals: "0", in: app)
    }

    @MainActor
    func pullClub(in app: XCUIApplication) {
        let scroll = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
            .press(forDuration: 0.1, thenDragTo:
                scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
    }

    @MainActor
    func assertNoParallelReads(in app: XCUIApplication) {
        waitLabel("shell.fixture.refresh.activeReads", equals: "0", in: app)
        waitLabel("shell.fixture.refresh.peakReads", equals: "1", in: app)
    }
}
