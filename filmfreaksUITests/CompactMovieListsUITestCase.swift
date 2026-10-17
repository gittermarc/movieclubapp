import XCTest

/// Exercises the production header and list area against the opt-in local store.
class CompactMovieListsUITestCase: RatingPersonalFilterUITestCase {
    let secondMovieID = "EF5F5377-261F-4627-9502-512BA103488E"
    let backlogMovieID = "C3B6B464-4F8A-40D6-A45C-267CB5709062"
    let secondBacklogMovieID = "9AC51C5E-F641-4CCD-BBED-FA9D5A713E2A"

    @MainActor
    func launchCompactLists(extraArguments: [String] = []) -> XCUIApplication {
        launchFixture(extraArguments: ["-rating-ui-compact-lists"] + extraArguments)
    }

    @MainActor
    func chooseListAction(_ identifier: String, in app: XCUIApplication) {
        let menu = app.buttons["content.controls.filterSort"]
        reveal(menu, in: app)
        menu.tap()
        let action = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 3))
        action.tap()
    }

    @MainActor
    func choosePerson(_ memberID: String, in app: XCUIApplication) {
        app.buttons["content.controls.filterSort"].tap()
        let submenu = app.buttons["content.filter.person"]
        XCTAssertTrue(submenu.waitForExistence(timeout: 3))
        submenu.tap()
        let person = app.buttons["content.filter.person.\(memberID)"]
        XCTAssertTrue(person.waitForExistence(timeout: 3))
        person.tap()
    }

    @MainActor
    func chooseView(_ style: String, in app: XCUIApplication) {
        let menu = app.buttons["content.controls.view"]
        reveal(menu, in: app)
        menu.tap()
        let action = app.buttons["content.view.\(style)"]
        XCTAssertTrue(action.waitForExistence(timeout: 3))
        action.tap()
    }

    @MainActor
    func chooseMode(_ title: String, in app: XCUIApplication) {
        let button = app.segmentedControls["content.list.mode"].buttons[title]
        reveal(button, in: app)
        button.tap()
    }

    @MainActor
    func assertResultCount(_ label: String, in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        assertLabel(label, identifier: "content.list.resultCount", in: app, file: file, line: line)
    }

    @MainActor
    func assertFirstMovie(_ movieID: String, in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "content.movie.open.")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5), file: file, line: line)
        let expected = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "identifier == %@", "content.movie.open.\(movieID)"), object: first
        )
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed, file: file, line: line)
    }

    @MainActor
    func search(_ text: String, in app: XCUIApplication) {
        let field = app.textFields["Filme durchsuchen"]
        reveal(field, in: app)
        field.tap()
        field.typeText(text + "\n")
        // Production search keeps focus for incremental queries; dismiss it via
        // the native action before interacting with a row or a menu.
        let cancel = app.buttons["Abbrechen"]
        if cancel.isHittable { cancel.tap() }
    }

    @MainActor
    func requestListDelete(_ movieID: String, in app: XCUIApplication) {
        let row = app.cells.containing(.button, identifier: "content.movie.open.\(movieID)").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft()
        let delete = app.buttons.matching(NSPredicate(format: "label IN %@", ["Löschen", "Delete"])).firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        delete.tap()
        XCTAssertTrue(app.alerts["Film löschen?"].waitForExistence(timeout: 3))
    }

    @MainActor
    func returnFromMovie(in app: XCUIApplication) {
        let back = app.navigationBars.buttons["Entwurfstest"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(app.buttons["content.controls.filterSort"].waitForExistence(timeout: 5))
    }
}
