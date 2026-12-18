import XCTest

/// Navigate the production library in a fresh, isolated shell session.
/// The test checks the actual buttons and the UUID selected by the split.
final class MovieBacklogRecommendationsUITests: MovieLibraryNavigationUITestCase {
    private let newer = "09000000-0000-4000-8000-000000000021"
    private let preferred = "09000000-0000-4000-8000-000000000022"
    private let club = "Nach Clubgeschmack"
    private let summary = "content.backlog.taste.status"

    @MainActor
    func testClubOrderOpensTheLocalMovieInAllPresentations() {
        let app = launchBacklog()
        chooseSort("content.backlog.taste", active: club, in: app)
        for (style, name) in [("compactList", "Liste (kompakt)"), ("cards", "Details"), ("posterGrid", "Cover-Grid")] {
            if style != "compactList" { choosePresentation(style, name: name, in: app) }
            assertFirst(preferred, style: style, in: app)
            checkReason(style: style, in: app)
            openMovie(preferred, style: style, in: app)
            app.buttons["shell.movies.back"].tap()
            assertCollection(in: app)
            waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
            assertSort(club, in: app)
        }
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        assertNoParallelReads(in: app)
    }

    @MainActor
    func testClubOrderRestoresStandardOrderAndAcceptsReselectingTheSameSort() {
        let app = launchBacklog()
        chooseSort("content.sort.titleAZ", active: "Titel A–Z", in: app)
        assertFirst(newer, style: "compactList", in: app)
        for exit in ["content.backlog.taste", "content.sort.titleAZ"] {
            chooseSort("content.backlog.taste", active: club, in: app)
            assertFirst(preferred, style: "compactList", in: app)
            let heading = app.descendants(matching: .any).matching(identifier: summary).firstMatch
            XCTAssertTrue(heading.waitForExistence(timeout: 5))
            chooseSort(exit, active: "Titel A–Z", in: app)
            assertFirst(newer, style: "compactList", in: app)
            XCTAssertTrue(heading.waitForNonExistence(timeout: 5))
            XCTAssertFalse(app.buttons["content.backlog.why.\(preferred)"].exists)
            waitLabel("content.list.resultCount", equals: "2 Filme", in: app)
        }
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
    }

    @MainActor
    private func launchBacklog() -> XCUIApplication {
        let app = launchRefresh(arguments: ["-shell-ui-start-narrow", "-shell-ui-movie-column-feedback",
                                            "-shell-ui-backlog-taste"])
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        waitLabel("shell.fixture.groupID", equals: "87F741F2-01DA-4652-86D9-77B887144511", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        assertCollection(in: app)
        app.segmentedControls["content.list.mode"].buttons["Backlog"].tap()
        assertSort("Neu hinzugefügt", in: app)
        choosePresentation("compactList", name: "Liste (kompakt)", in: app)
        assertFirst(newer, style: "compactList", in: app)
        return app
    }

    @MainActor
    private func choosePresentation(_ style: String, name: String, in app: XCUIApplication) {
        let control = app.buttons["content.controls.view"]
        control.tap()
        let option = app.buttons["content.view.\(style)"]
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        waitValue(name, of: control)
    }

    @MainActor
    private func chooseSort(_ identifier: String, active: String, in app: XCUIApplication) {
        app.buttons["content.controls.filterSort"].tap()
        // Native menus may drop the identifier of an action with a checkmark.
        let label = identifier == "content.backlog.taste" ? club : active
        let option = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@",
                                                       identifier, label)).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        assertSort(active, in: app)
    }

    @MainActor
    private func assertSort(_ label: String, in app: XCUIApplication) {
        waitValue("Ausgewählt: \(label)", of: app.buttons["content.controls.filterSort"])
    }

    @MainActor
    private func waitValue(_ value: String, of control: XCUIElement) {
        let predicate = NSPredicate(format: "value == %@", value)
        let match = XCTNSPredicateExpectation(predicate: predicate, object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: 5), .completed, "Erwartet \(value) an \(control)")
    }

    @MainActor
    private func assertFirst(_ id: String, style: String, in app: XCUIApplication) {
        let prefix = style == "posterGrid" ? "rating.movie.grid." : "content.movie.open."
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        let expected = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "identifier == %@", prefix + id), object: first)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed,
                       "Erste Film-ID in \(style) sollte \(id) sein. Gefunden wurde \(first.exists ? first.identifier : "kein Film").")
    }

    @MainActor
    private func checkReason(style: String, in app: XCUIApplication) {
        let why = app.buttons["content.backlog.why.\(preferred)"]
        if style != "cards" {
            revealByScrolling(why, in: app, attempts: 8, inset: app.buttons["content.controls.view"])
            XCTAssertTrue(why.waitForExistence(timeout: 5))
            XCTAssertGreaterThanOrEqual(why.frame.width, 44)
            XCTAssertGreaterThanOrEqual(why.frame.height, 44)
            why.tap()
        }
        let text = app.staticTexts["content.backlog.reason.\(preferred)"]
        if !text.exists {
            revealByScrolling(text, in: app, attempts: 8, inset: app.buttons["content.controls.view"])
        }
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        XCTAssertTrue(text.label.contains("Mira Wolf"), text.label)
        if style != "cards" {
            revealByScrolling(why, in: app, attempts: 8, inset: app.buttons["content.controls.view"])
            why.tap()
            XCTAssertTrue(text.waitForNonExistence(timeout: 5))
        }
    }
}
