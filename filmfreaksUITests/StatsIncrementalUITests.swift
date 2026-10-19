import XCTest

final class StatsIncrementalUITests: AppShellUITestCase {
    @MainActor
    func testLocalMetricsAreVisibleWhilePopularityWaitsAndVisibleRowsKeepTheirOrder() {
        let app = launchStats()
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["8.0"].firstMatch.exists)
        let first = app.buttons["stats.actor.920001"]
        revealStats(first, in: app)
        waitState("stats.actors.state", value: "loading", in: app)
        app.buttons["shell.fixture.stats.release"].tap()
        waitState("stats.actors.state", value: "complete", in: app)
        XCTAssertTrue(first.exists)
        XCTAssertFalse(app.buttons["stats.actor.920080"].exists)
        let apply = app.buttons["stats.actors.applyOrder"]
        for _ in 0..<40 {
            if apply.exists && apply.isHittable { break }
            statsScroll(in: app).swipeDown()
        }
        XCTAssertTrue(apply.isHittable)
        apply.tap()
        revealStats(app.buttons["stats.actor.920080"], in: app)
        XCTAssertFalse(app.buttons["stats.actors.applyOrder"].exists)
        returnToMetrics(in: app)
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["8.0"].firstMatch.exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    func testOptionalOfflineFailureKeepsMetricsAndDoesNotReloadIdenticalInputsOnTabReturn() {
        let app = launchStats()
        app.buttons["shell.fixture.stats.fail"].tap()
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["8.0"].firstMatch.exists)
        revealStats(app.buttons["stats.actor.920001"], in: app)
        waitState("stats.actors.state", value: "unavailable", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        returnToMetrics(in: app)
        XCTAssertTrue(app.staticTexts["3 Filme"].firstMatch.exists)
    }

    @MainActor
    func testLocalPersonDetailsRemainAvailableBeforeTheOptionalRankingCompletes() {
        let app = launchStats()
        let first = app.buttons["stats.actor.920001"]
        revealStats(first, in: app)
        first.tap()
        XCTAssertTrue(app.staticTexts["Lokaler Darsteller 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Ausschließlich lokale Personendaten der isolierten Statistik-Fixture."].exists)
        app.buttons["Fertig"].tap()
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        app.buttons["shell.fixture.stats.release"].tap()
        waitState("stats.actors.state", value: "complete", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    private func launchStats() -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-stats-progress"])
        selectTab("Statistik", rawValue: "stats", in: app)
        waitState("stats.snapshot.state", value: "available", in: app)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        waitLabel("shell.fixture.stats.selectedPeople", equals: "80", in: app)
        return app
    }

    @MainActor
    private func revealStats(_ element: XCUIElement, in app: XCUIApplication) {
        let section = app.buttons["stats.section.filmYear"]
        if section.value as? String != "Geöffnet" {
            for _ in 0..<40 {
                if section.isHittable { break }
                statsScroll(in: app).swipeUp()
            }
            XCTAssertTrue(section.isHittable)
            section.tap()
        }
        for _ in 0..<40 {
            if element.exists && element.isHittable { return }
            statsScroll(in: app).swipeUp()
        }
        XCTFail("Statistikelement nicht erreichbar: \(element.identifier)")
    }

    @MainActor
    private func returnToMetrics(in app: XCUIApplication) {
        for _ in 0..<40 {
            if app.staticTexts["3 Filme"].firstMatch.isHittable { return }
            statsScroll(in: app).swipeDown()
        }
        XCTFail("Die lokalen Kennzahlen sind nicht erreichbar.")
    }

    @MainActor
    private func waitState(_ identifier: String, value: String, in app: XCUIApplication) {
        let element = app.staticTexts[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed)
    }

    @MainActor
    private func statsScroll(in app: XCUIApplication) -> XCUIElement {
        let direct = app.scrollViews["stats.scroll"]
        if direct.exists { return direct }
        let shell = app.scrollViews["shell.tab.stats"]
        if shell.exists { return shell }
        // A native root accessibility wrapper can own the shell identifier.
        // Pick the vertical viewport instead of the fixture's short control rail.
        return app.scrollViews.allElementsBoundByIndex.filter(\.isHittable)
            .max { $0.frame.height < $1.frame.height } ?? app
    }
}
