import XCTest

extension MovieSearchThemeUITests {
    @MainActor
    func testFreshClubAndPersonalShelvesKeepTheirSourceAndSelection() {
        let app = launchDiscover("redCarpet", arguments: [
            "-shell-ui-recommendations", "-shell-ui-recommendations-personal"
        ])
        let club = app.buttons["discover.club.perspective.club"]
        let personal = app.buttons["discover.club.perspective.personal"]
        let prefix = "shell.fixture.recommendations."
        let clubOrder = ([951001, 951003, 951002] + Array(951004..<951013))
            .map { String($0) }.joined(separator: ",")
        for style in ["redCarpet", "driveIn"] {
            waitLabel(prefix + "order", equals: clubOrder, in: app)
            waitLabel(prefix + "requests", equals: "3", in: app)
            waitLabel(prefix + "popularSubscriptions", equals: "1", in: app)
            showDiscover(club, in: app)
            XCTAssertTrue(club.isSelected)
            XCTAssertFalse(personal.isSelected)
            XCTAssertEqual(club.label, "Für euch empfohlen")
            waitLabel("discover.club.951001.reason",
                      equals: "Vorgeschlagen zu „Nachtzug“ und „Morgenrot“", in: app)
            capture(style, "Club", in: app)
            if style == "redCarpet" { changeTheme(to: "driveIn", pages: "none", in: app) }
        }
        showDiscover(personal, in: app)
        personal.tap()
        for style in ["driveIn", "redCarpet"] {
            waitLabel(prefix + "order", equals: "951003", in: app)
            waitLabel(prefix + "requests", equals: "4", in: app)
            waitLabel(prefix + "popularSubscriptions", equals: "1", in: app)
            XCTAssertTrue(personal.wait(for: \.isSelected, toEqual: true, timeout: 5))
            XCTAssertFalse(club.isSelected)
            XCTAssertEqual(personal.label, "Für dich empfohlen")
            waitLabel("discover.club.951003.reason", equals: "Vorgeschlagen zu „Küstenlicht“", in: app)
            capture(style, "Persoenlich", in: app)
            if style == "driveIn" { changeTheme(to: "redCarpet", pages: "none", in: app) }
        }
        showDiscover(club, in: app, forward: false)
        club.tap()
        waitLabel(prefix + "order", equals: clubOrder, in: app)
        waitLabel(prefix + "requests", equals: "4", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        XCTAssertFalse(app.buttons["discover.search.clear"].exists)
    }

    @MainActor
    func testHeldDiscoveryFailureAndExplicitRetrySurviveBothThemes() {
        let app = launchDiscover("driveIn", arguments: ["-shell-ui-discovery-progress"])
        let prefix = "shell.fixture.discovery."
        waitLabel(prefix + "topRated.count", equals: "1", in: app)
        waitLabel(prefix + "popular.count", equals: "1", in: app)
        let card = app.buttons["discover.movie.910018.details"]
        showDiscover(card, in: app)
        app.buttons[prefix + "topRated.fail"].tap()
        let retry = app.buttons["discover.shelf.topRated.refresh"]
        let phase = app.staticTexts["discover.shelf.topRated.state"]
        for style in ["driveIn", "redCarpet"] {
            XCTAssertTrue(phase.waitForExistence(timeout: 5))
            let check = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "failed"),
                                                  object: phase)
            XCTAssertEqual(XCTWaiter.wait(for: [check], timeout: 5), .completed)
            XCTAssertTrue(card.exists)
            showDiscover(retry, in: app, forward: false)
            XCTAssertTrue(retry.isEnabled)
            waitLabel(prefix + "topRated.count", equals: "1", in: app)
            waitLabel(prefix + "popular.count", equals: "1", in: app)
            capture(style, "Regal-Fehler", in: app)
            if style == "driveIn" { changeTheme(to: "redCarpet", pages: "none", in: app) }
        }
        retry.tap()
        waitLabel(prefix + "topRated.count", equals: "2", in: app)
        waitLabel(prefix + "popular.count", equals: "1", in: app)
        app.buttons[prefix + "topRated.release"].tap()
        app.buttons[prefix + "popular.release"].tap()
        let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "ready"),
                                               object: phase)
        XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 5), .completed)
        XCTAssertTrue(card.exists)
        showDiscover(app.buttons["discover.movie.910010.details"], in: app)
        changeTheme(to: "driveIn", pages: "none", in: app)
        waitLabel(prefix + "topRated.count", equals: "2", in: app)
        waitLabel(prefix + "popular.count", equals: "1", in: app)
    }
}
