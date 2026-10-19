import XCTest

final class MovieSearchProgressUITests: AppShellUITestCase {
    @MainActor
    func testCachedCardsPartialFailureTargetedHeaderRetryAndGlobalRefresh() {
        let app = launchProgress()
        let card = app.buttons["discover.movie.910018.details"]
        reveal(card, in: app)
        XCTAssertTrue(card.exists)
        waitPhase("topRated", "refreshing", in: app)
        waitLabel("shell.fixture.discovery.popular.count", equals: "1", in: app)
        app.buttons["shell.fixture.discovery.topRated.fail"].tap()
        waitPhase("topRated", "failed", in: app)
        XCTAssertTrue(card.exists)
        let retry = app.buttons["discover.shelf.topRated.refresh"]
        for _ in 0..<12 {
            if retry.exists && retry.isHittable { break }
            app.scrollViews["discover.scroll"].swipeDown()
        }
        XCTAssertTrue(retry.isEnabled)
        retry.tap()
        waitLabel("shell.fixture.discovery.topRated.count", equals: "2", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.discovery.popular.count"].label, "1")
        XCTAssertTrue(card.exists)
        app.buttons["shell.fixture.discovery.topRated.release"].tap()
        waitPhase("topRated", "ready", in: app)
        // Popular is deliberately still held. Completing topRated must not wait.
        XCTAssertEqual(app.staticTexts["shell.fixture.discovery.popular.count"].label, "1")
        app.buttons["shell.fixture.discovery.popular.release"].tap()
        let popular = app.scrollViews["discover.shelf.popular"]
        reveal(popular, in: app)
        waitPhase("popular", "ready", in: app)
        let refresh = app.buttons["discover.refresh.all"]
        for _ in 0..<12 {
            if refresh.exists && refresh.isHittable { break }
            app.scrollViews["discover.scroll"].swipeDown()
        }
        XCTAssertTrue(refresh.isHittable)
        refresh.tap()
        waitLabel("shell.fixture.discovery.topRated.count", equals: "3", in: app)
        waitLabel("shell.fixture.discovery.popular.count", equals: "2", in: app)
        XCTAssertTrue(card.exists)
        waitPhase("topRated", "refreshing", in: app)
        app.buttons["shell.fixture.discovery.topRated.release"].tap()
        app.buttons["shell.fixture.discovery.popular.release"].tap()
        waitPhase("topRated", "ready", in: app)
    }

    @MainActor
    func testTabRoundTripResumesOnlyTheInterruptedRow() {
        let app = launchProgress()
        app.buttons["shell.fixture.discovery.topRated.release"].tap()
        waitPhase("topRated", "ready", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        waitLabel("shell.fixture.discovery.popular.count", equals: "2", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.discovery.topRated.count"].label, "1")
        app.buttons["shell.fixture.discovery.popular.release"].tap()
        reveal(app.scrollViews["discover.shelf.popular"], in: app)
        waitPhase("popular", "ready", in: app)
    }

    @MainActor
    private func launchProgress() -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-discovery-progress"])
        selectTab("Entdecken", rawValue: "discover", in: app)
        waitLabel("shell.fixture.discovery.topRated.count", equals: "1", in: app)
        waitLabel("shell.fixture.discovery.popular.count", equals: "1", in: app)
        return app
    }

    @MainActor
    private func waitPhase(_ kind: String, _ phase: String, in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        let state = app.staticTexts["discover.shelf.\(kind).state"]
        XCTAssertTrue(state.waitForExistence(timeout: 5), file: file, line: line)
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", phase), object: state)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed, file: file, line: line)
    }
}
