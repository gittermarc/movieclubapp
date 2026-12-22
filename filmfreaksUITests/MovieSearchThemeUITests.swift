import XCTest

final class MovieSearchThemeUITests: AppShellUITestCase {
    @MainActor
    func testFocusedFieldKeepsSortedResultsWithoutAnotherRequest() {
        let app = launchDiscover("redCarpet")
        let field = app.textFields["discover.search.field"]
        field.tap()
        field.typeText("New York\n")
        waitLabel("discover.search.count", equals: "8 von 16 Treffer", in: app)
        let sort = app.buttons["discover.search.sort"]
        sort.tap()
        app.buttons["Titel A–Z"].tap()
        XCTAssertEqual(sort.value as? String, "Titel A–Z")
        field.tap()
        let first = app.buttons["search.result.910010.details"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        let title = first.label
        XCTAssertTrue(title.contains("Rückkehr nach Hause"))
        capture("redCarpet", "Suchfokus", in: app)
        changeTheme(to: "driveIn", pages: "1", focus: "focused", in: app)
        XCTAssertEqual(first.label, title)
        XCTAssertEqual(field.value as? String, "New York")
        XCTAssertEqual(sort.value as? String, "Titel A–Z")
        waitLabel("discover.search.count", equals: "8 von 16 Treffer", in: app)
        capture("driveIn", "Suchfokus", in: app)
        // No second tap. A remounted or unfocused field cannot receive this character.
        field.typeText("!")
        XCTAssertTrue((field.value as? String)?.contains("!") == true)
    }

    @MainActor
    func testPaginationAndVisibleResultAnchorSurviveBothThemes() throws {
        let app = launchDiscover("driveIn")
        let field = app.textFields["discover.search.field"]
        field.tap()
        field.typeText("New York\n")
        waitLabel("discover.search.count", equals: "8 von 16 Treffer", in: app)
        let later = app.buttons["search.result.910020.details"]
        showDiscover(later, in: app, results: true)
        XCTAssertTrue(later.isHittable)
        let title = later.label
        capture("driveIn", "Zweite-Seite", in: app)
        changeTheme(to: "redCarpet", pages: "1,2", in: app)
        let id = try XCTUnwrap(Int(app.staticTexts["shell.fixture.searchTheme.anchor"].label))
        let scroll = app.scrollViews["discover.results.scroll"]
        let anchor = app.buttons["search.result.\(id).details"]
        let actions = app.buttons["search.result.\(id).backlog"]
        XCTAssertTrue((anchor.exists && anchor.frame.intersects(scroll.frame))
                      || (actions.exists && actions.frame.intersects(scroll.frame)))
        XCTAssertEqual(field.value as? String, "New York")
        XCTAssertEqual(later.label, title)
        XCTAssertTrue(later.frame.intersects(scroll.frame))
        capture("redCarpet", "Zweite-Seite", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertEqual(field.value as? String, "New York")
        XCTAssertTrue(later.waitForExistence(timeout: 5))
        XCTAssertEqual(later.label, title)
        showDiscover(app.buttons["discover.search.sort"], in: app, results: true, forward: false)
        waitLabel("discover.search.count", equals: "16 von 16 Treffer", in: app)
    }

    @MainActor
    func testEmptyAndFailedSearchRecoverOnlyAfterExplicitSubmit() {
        let app = launchDiscover("redCarpet")
        let field = app.textFields["discover.search.field"]
        field.tap()
        field.typeText("Leer\n")
        let empty = app.staticTexts["Keine Treffer. Bitte prüfe die Schreibweise."]
        XCTAssertTrue(empty.waitForExistence(timeout: 5))
        capture("redCarpet", "Leer", in: app)
        changeTheme(to: "driveIn", pages: "1", in: app)
        XCTAssertEqual(field.value as? String, "Leer")
        XCTAssertTrue(empty.exists)
        capture("driveIn", "Leer", in: app)
        app.buttons["discover.search.clear"].tap()
        XCTAssertTrue(app.scrollViews["discover.shelf.popular"].waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Versuch\n")
        let retry = app.buttons["discover.search.retry"]
        for style in ["driveIn", "redCarpet"] {
            waitLabel("discover.search.error", equals: "Du bist offline. Prüfe deine Internetverbindung.", in: app)
            XCTAssertTrue(retry.isHittable)
            XCTAssertGreaterThanOrEqual(retry.frame.height, 44)
            XCTAssertFalse(empty.exists)
            XCTAssertEqual(field.value as? String, "Versuch")
            capture(style, "Suchfehler", in: app)
            if style == "driveIn" { changeTheme(to: "redCarpet", pages: "1,1", in: app) }
        }
        retry.tap()
        waitLabel("discover.search.count", equals: "8 von 16 Treffer", in: app)
        XCTAssertFalse(retry.exists)
        XCTAssertEqual(field.value as? String, "Versuch")
        changeTheme(to: "driveIn", pages: "1,1,1", in: app)
    }
}
