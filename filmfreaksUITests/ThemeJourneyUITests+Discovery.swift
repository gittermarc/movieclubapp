import XCTest

@MainActor
extension ThemeJourneyUITests {
    func visitDiscovery(_ cinema: Cinema, in app: XCUIApplication) {
        visit("Entdecken", tab: "discover", cinema: cinema, in: app)
        let field = app.textFields["discover.search.field"]
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 8))
        let query = "Kino"
        if cinema == .redCarpet {
            field.tap()
            field.typeText(query + "\n")
        }
        // The second pass must find the original text and hit without retyping.
        let hit = app.buttons["search.result.910010.details"]
        XCTAssertTrue(hit.wait(for: \.isHittable, toEqual: true, timeout: 8))
        XCTAssertEqual(field.value as? String, query)
        let title = "Lokaler Suchtreffer"
        XCTAssertTrue(hit.label.contains(title))
        record(.discover, cinema, in: app)

        hit.tap()
        let scroll = app.scrollViews["search.detail.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 8), searchDetailFailure(in: app))
        let heading = app.descendants(matching: .any).matching(identifier: "movie.metadata.hero.title").firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 5))
        XCTAssertEqual(heading.label, title)
        let bar = app.navigationBars[title]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        record(.detail, cinema, in: app)

        // Ordinary search uses a native sheet. Its only dismissal here is a gesture.
        bar.swipeDown(velocity: .fast)
        if !scroll.waitForNonExistence(timeout: 3) {
            scroll.swipeDown(velocity: .fast)
        }
        XCTAssertTrue(scroll.waitForNonExistence(timeout: 5))
        XCTAssertTrue(hit.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertEqual(field.value as? String, query)
    }

    func visitStatistics(_ cinema: Cinema, in app: XCUIApplication) {
        visit("Statistik", tab: "stats", cinema: cinema, in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
        let period = app.buttons["stats.range.all"]
        XCTAssertTrue(period.waitForExistence(timeout: 5))
        XCTAssertEqual(period.value as? String, "Ausgewählt")
        XCTAssertTrue(app.staticTexts["7 Filme"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["6.7"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["von 10 · Bewertung"].firstMatch.exists)
        record(.statistics, cinema, in: app)
    }
}
