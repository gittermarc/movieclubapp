import XCTest

final class MovieNightSchedulingUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testEmbeddedConfirmationShowsIndependentCountsAndCanBeAbandoned() {
        let app = launchClub(scenario: "night-completion")
        app.buttons["shell.fixture.profile"].tap()
        tapClub("next-night", in: app)
        openScheduling(in: app)
        waitLabel("movieNight.scheduling.counts", equals: "2 dabei · 0 abgesagt · 0 offen", in: app)
        XCTAssertTrue(app.staticTexts["movieNight.scheduling.explanation"].label.contains("Niemandem wird stellvertretend zugesagt"))
        app.buttons["movieNight.scheduling.cancel"].tap()
        XCTAssertTrue(app.buttons["movieNight.actions"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["movieNight.scheduling.author"].exists)
        openScheduling(in: app)
        app.buttons["movieNight.scheduling.cancel"].tap()
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testExplicitEmbeddedSchedulingSurvivesAnOwnDeclineAndHomeShowsTheSameCounts() {
        let app = launchClub(scenario: "night-completion")
        app.buttons["shell.fixture.profile"].tap()
        tapClub("next-night", in: app)
        openScheduling(in: app)
        confirmScheduling(in: app)
        let author = app.staticTexts["movieNight.scheduling.author"]
        XCTAssertTrue(author.waitForExistence(timeout: 5))
        XCTAssertEqual(author.label, "Festgelegt von Shell-Profil Zwei")
        let decline = app.buttons["Nein"]
        reveal(decline, in: app)
        decline.tap()
        waitLabel("movieNight.planning.feedback", equals: "Gespeichert.", in: app)
        let counts = app.staticTexts["movieNight.participants.counts"]
        reveal(counts, in: app)
        waitLabel("movieNight.participants.counts", equals: "1 dabei · 1 abgesagt · 0 offen", in: app)
        closeMovieNight(in: app)
        let home = app.buttons["shell.club.next-night"]
        reveal(home, in: app)
        waitForLabel(home, containing: "Festgelegt", in: app)
        waitForLabel(home, containing: "1 dabei · 1 abgesagt · 0 offen", in: app)
        tapClub("next-night", in: app)
        openScheduling(in: app, release: true)
        XCTAssertTrue(app.staticTexts["movieNight.scheduling.explanation"].label.contains("sonst wird er zum Vorschlag"))
        confirmScheduling(in: app)
        XCTAssertFalse(app.staticTexts["movieNight.scheduling.author"].exists)
        closeMovieNight(in: app)
        waitForLabel(app.buttons["shell.club.next-night"], containing: "Vorschlag", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testCalendarHostReleasesTheFactAndRetainsAutomaticUnanimity() {
        let app = launchClub(scenario: "night-completion")
        app.buttons["shell.fixture.profile"].tap()
        app.buttons["shell.fixture.completion.calendar"].tap()
        let row = app.buttons["movieNight.calendar.event.\(nextNightID)"]
        reveal(row, in: app)
        row.tap()
        openScheduling(in: app)
        confirmScheduling(in: app)
        XCTAssertTrue(app.staticTexts["movieNight.scheduling.author"].waitForExistence(timeout: 5))
        openScheduling(in: app, release: true)
        XCTAssertTrue(app.staticTexts["movieNight.scheduling.explanation"].label.contains("automatisch geplant"))
        confirmScheduling(in: app)
        XCTAssertFalse(app.staticTexts["movieNight.scheduling.author"].exists)
        closeMovieNight(in: app)
        reveal(row, in: app)
        waitForLabel(row, containing: "Geplant", in: app)
        XCTAssertFalse(row.label.contains("Festgelegt"))
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testLargeTypeNarrowConfirmationKeepsItsOnlyCommitActionReachable() {
        let app = launchAdaptiveClub(scenario: "night-completion",
                                     arguments: ["-club-home-large-text", "-shell-ui-night-viewport"])
        fixtureAction("profile", in: app)
        fixtureAction("resize.compact", in: app)
        waitLabel("shell.fixture.width", equals: "540", in: app)
        openNarrowNight(in: app)
        openScheduling(in: app)
        let confirm = app.buttons["movieNight.scheduling.confirm"]
        checkNightFooter(confirm, in: app)
        XCTAssertTrue(confirm.isEnabled && confirm.frame.height >= 44)
        XCTAssertEqual(app.buttons.matching(identifier: "movieNight.scheduling.confirm").count, 1)
        app.buttons["movieNight.scheduling.cancel"].tap()
        XCTAssertTrue(app.buttons["movieNight.actions"].waitForExistence(timeout: 5))
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    private func openScheduling(in app: XCUIApplication, release: Bool = false) {
        let menu = app.buttons["movieNight.actions"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        let action = app.buttons[release ? "movieNight.scheduling.release" : "movieNight.scheduling.open"]
        XCTAssertTrue(action.waitForExistence(timeout: 5) && action.isEnabled)
        action.tap()
        XCTAssertTrue(app.buttons["movieNight.scheduling.cancel"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func confirmScheduling(in app: XCUIApplication) {
        let action = app.buttons["movieNight.scheduling.confirm"]
        // The confirmation is pinned below the form in both hosts.
        // Dragging the content cannot bring this button into view.
        checkNightFooter(action, in: app)
        XCTAssertTrue(action.exists)
        XCTAssertTrue(action.isHittable)
        XCTAssertTrue(action.isEnabled)
        print("PR11-FIX02 Terminbestätigung erreichbar. Ziel=\(action.frame)")
        action.tap()
        XCTAssertTrue(action.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.buttons["movieNight.actions"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitForLabel(_ element: XCUIElement, containing text: String, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 8), .completed)
    }
}
