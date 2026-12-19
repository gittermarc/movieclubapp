import XCTest

final class StatsPresentationUITests: AppShellUITestCase {
    @MainActor
    func testClearOverviewAndDisclosuresSurviveTabChangesWithoutReloadingPeople() {
        let app = launchStats()
        XCTAssertTrue(app.staticTexts["3 Filme"].exists)
        XCTAssertTrue(app.staticTexts["8.0"].exists)
        XCTAssertTrue(app.staticTexts["von 10 · Fazit"].exists)
        for section in ["taste", "filmYear", "members"] {
            XCTAssertEqual(app.buttons["stats.section.\(section)"].value as? String, "Geschlossen")
        }
        openSection("members", in: app)
        seek(app.staticTexts["Bewertungsbeteiligung"], in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        XCTAssertEqual(app.buttons["stats.section.members"].value as? String, "Geöffnet")
        XCTAssertEqual(app.buttons["stats.section.taste"].value as? String, "Geschlossen")
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
        overview(in: app)
        XCTAssertTrue(app.staticTexts["3 Filme"].exists)
        XCTAssertTrue(app.staticTexts["8.0"].exists)
    }

    @MainActor
    func testRepeatedTasteCommandsOpenTheClosedSectionAndReachTheExistingAnchor() {
        let app = launchStats()
        for _ in 0..<2 {
            fixtureAction("taste", in: app)
            let title = app.staticTexts["Geschmack & Dynamik"].firstMatch
            let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: title)
            XCTAssertEqual(XCTWaiter.wait(for: [reached], timeout: 8), .completed)
            XCTAssertEqual(app.buttons["stats.section.taste"].value as? String, "Geöffnet")
            overview(in: app)
            let header = app.buttons["stats.section.taste"]
            seek(header, in: app)
            header.tap()
            XCTAssertEqual(header.value as? String, "Geschlossen")
            XCTAssertFalse(title.exists)
        }
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    func testExistingGenreLocationAndSuggesterFilmListsAndSecondaryDestinationsRemainReachable() {
        let app = launchStats()
        openSection("filmYear", in: app)
        let genre = app.buttons["stats.genre.Drama"]
        seek(genre, in: app)
        genre.tap()
        XCTAssertTrue(app.navigationBars["Drama"].waitForExistence(timeout: 5))
        XCTAssertTrue(filmTitle(1, in: "genre", app: app).exists)
        app.navigationBars["Drama"].buttons["Fertig"].tap()
        let location = app.buttons["stats.location.Kino"]
        // The actors card separates genre and location. A swipe can pass Kino.
        // Follow the measured button and use the next section only for orientation.
        revealInViewport(location, name: "stats.location.Kino", scroll: statsScroll(in: app),
                         in: app, attempts: 40, successor: app.buttons["stats.section.members"])
        XCTAssertTrue(location.isHittable)
        location.tap()
        XCTAssertTrue(app.navigationBars["Kino"].waitForExistence(timeout: 5))
        XCTAssertTrue(filmTitle(1, in: "location", app: app).exists)
        XCTAssertTrue(filmTitle(3, in: "location", app: app).exists)
        XCTAssertFalse(filmTitle(2, in: "location", app: app).exists)
        app.navigationBars["Kino"].buttons["Fertig"].tap()
        openSection("members", in: app)
        let suggester = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "stats.suggester.")).firstMatch
        seek(suggester, in: app)
        suggester.tap()
        XCTAssertTrue(app.navigationBars["Vorgeschlagen von"].waitForExistence(timeout: 5))
        XCTAssertTrue(filmTitle(2, in: "suggester", app: app).exists)
        app.navigationBars["Vorgeschlagen von"].buttons["Fertig"].tap()
        for section in ["members", "filmYear"] {
            overview(in: app)
            let header = app.buttons["stats.section.\(section)"]
            seek(header, in: app)
            header.tap()
        }
        for (id, title) in [("timeline", "Timeline"), ("goals", "Ziele")] {
            overview(in: app)
            let button = app.buttons["shell.stats.\(id)"]
            seek(button, in: app)
            button.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 8))
        }
    }

    @MainActor
    func testMaximumTextKeepsFiltersAndSummaryReadableInTheOfferedWindow() {
        let app = launchStats(arguments: ["-shell-ui-scroll-viewport", "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"])
        fixtureAction("resize.compact", in: app)
        let period = app.buttons["stats.range.last30"]
        overview(in: app, measureWrappedFilters: true)
        measure(period, in: app)
        XCTAssertGreaterThanOrEqual(period.frame.height, 44)
        let average = app.staticTexts["8.0"].firstMatch
        measure(average, in: app)
        let viewport = statsScroll(in: app).frame
        XCTAssertGreaterThan(average.frame.height, 0)
        XCTAssertGreaterThanOrEqual(average.frame.minX, viewport.minX - 1)
        XCTAssertLessThanOrEqual(average.frame.maxX, viewport.maxX + 1)
        measure(app.staticTexts["Bewertungsabdeckung"].firstMatch, in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.stats.loads"].label, "1")
    }

    @MainActor
    private func filmTitle(_ index: Int, in sheet: String, app: XCUIApplication) -> XCUIElement {
        // Highlights behind the sheet also expose these labels. Match the
        // actual title leaves as in the month-list acceptance test.
        app.staticTexts.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label == %@",
            "stats.drilldown.\(sheet).title.", "Lokaler Statistikfilm \(index)"
        )).firstMatch
    }

    @MainActor
    private func launchStats(arguments: [String] = []) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-stats-progress"] + arguments)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        return app
    }

    @MainActor
    private func overview(in app: XCUIApplication, measureWrappedFilters: Bool = false) {
        openGlobalDestination("Statistikübersicht", navigationTitle: "Statistiken", in: app)
        let filter = app.buttons["stats.range.all"]
        if measureWrappedFilters { measure(filter, in: app) }
        let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: filter)
        XCTAssertEqual(XCTWaiter.wait(for: [reached], timeout: 8), .completed)
    }

    @MainActor
    private func measure(_ element: XCUIElement, in app: XCUIApplication) {
        // At maximum text “Gesamte Zeit” can wrap below “Letzte 30 Tage”.
        // Reach both directions within the exposed statistics scroll view.
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(element, scroll: statsScroll(in: app), below: header, in: app,
                             centerWrappedStats: true)
    }

    @MainActor
    private func openSection(_ id: String, in app: XCUIApplication) {
        overview(in: app)
        let header = app.buttons["stats.section.\(id)"]
        seek(header, in: app)
        if header.value as? String != "Geöffnet" { header.tap() }
        XCTAssertEqual(header.value as? String, "Geöffnet")
    }

    @MainActor
    private func seek(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<40 {
            if element.exists && element.isHittable { return }
            statsScroll(in: app).swipeUp()
        }
        XCTFail("Statistikelement nicht erreichbar: \(element.identifier)")
    }

    @MainActor
    private func statsScroll(in app: XCUIApplication) -> XCUIElement {
        let direct = app.scrollViews["stats.scroll"]
        if direct.exists { return direct }
        let shell = app.scrollViews["shell.tab.stats"]
        if shell.exists { return shell }
        return app.scrollViews.allElementsBoundByIndex.filter(\.isHittable)
            .max { $0.frame.height < $1.frame.height } ?? app
    }
}
