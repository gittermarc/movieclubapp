import CoreGraphics
import XCTest

/// Exercise both removal paths through the production shell. Only the local
/// TMDb responses and the existing PR05 collection are fixture inputs.
final class MovieFeedbackUITests: AppShellSettingsUITestCase {
    private let original = Array(951001..<951013)
    private let promoted = Array(951002..<951014)
    private let probe = "shell.fixture.recommendations."

    @MainActor
    func testHidingARecommendationPromotesTheThirteenthAndUndoRestoresTheOrder() {
        let app = launchAndHideFirstFilm()
        let undo = app.buttons["recommendations.undo"]
        XCTAssertTrue(undo.wait(for: \.isHittable, toEqual: true, timeout: 5))
        assertActionSize(undo)
        undo.tap()
        waitLabel(probe + "feedback", equals: "saved-0", in: app)
        waitOrder(original, in: app)
        XCTAssertTrue(undo.waitForNonExistence(timeout: 5))
        waitLabel(probe + "subscriptions", equals: "1", in: app)
        waitLabel(probe + "requests", equals: "3", in: app)
        waitLabel(probe + "backlog", equals: "0", in: app)
    }

    @MainActor
    func testRelaunchRestoresHiddenFilmFromSettingsAndKeepsTheListEmpty() {
        let app = launchAndHideFirstFilm()
        relaunch(app)
        openRecommendations(in: app, status: "saved-1", order: promoted)
        XCTAssertFalse(app.buttons["recommendations.undo"].exists)

        // The same movie remains available in a non-personalized row.
        let popular = app.scrollViews["discover.shelf.popular"]
        let duplicate = popular.buttons["discover.movie.951001.details"]
        show(duplicate, name: "Beliebt", in: app)
        XCTAssertTrue(duplicate.label.contains("Blaue Stunde"))

        openDirectSettings(in: app)
        let search = app.searchFields["Einstellungen durchsuchen"]
        XCTAssertTrue(search.wait(for: \.isHittable, toEqual: true, timeout: 5))
        search.tap()
        search.typeText("Ausgeblendete Empfehlungen\n")
        let link = app.buttons["settings.hiddenRecommendations"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings.display"].waitForNonExistence(timeout: 5))
        reveal(link, in: app)
        link.tap()
        XCTAssertTrue(app.navigationBars["Ausgeblendete Empfehlungen"].waitForExistence(timeout: 5))
        let restore = app.buttons["settings.hiddenRecommendations.restore.951001"]
        reveal(restore, in: app)
        XCTAssertEqual(restore.label, "Blaue Stunde wieder einblenden")
        assertActionSize(restore)
        restore.tap()
        let empty = app.staticTexts["settings.hiddenRecommendations.empty"]
        XCTAssertTrue(empty.waitForExistence(timeout: 5))
        XCTAssertTrue(restore.waitForNonExistence(timeout: 5))
        waitLabel(probe + "feedback", equals: "saved-0", in: app)
        leaveSettings(in: app, returningTo: "discover")
        waitOrder(original, in: app)

        relaunch(app)
        openRecommendations(in: app, status: "saved-0", order: original)
    }

    @MainActor
    private func launchAndHideFirstFilm() -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-recommendations", "-shell-ui-recommendations-feedback"])
        openRecommendations(in: app, status: "missing", order: original)
        let shelf = app.scrollViews["discover.shelf.personalizedRecommendations"]
        let menu = shelf.buttons["discover.movie.951001.menu"]
        show(menu, name: "Menü", in: app)
        menu.tap()
        let predicate = NSPredicate(format: "identifier == %@ OR label == %@",
                                    "recommendations.hide.951001", "Für mich ausblenden")
        let action = app.buttons.matching(predicate).firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        XCTAssertTrue(action.wait(for: \.isHittable, toEqual: true, timeout: 5))
        action.tap()
        waitLabel(probe + "feedback", equals: "saved-1", in: app)
        waitOrder(promoted, in: app)
        XCTAssertTrue(menu.waitForNonExistence(timeout: 5))
        return app
    }

    @MainActor
    private func relaunch(_ app: XCUIApplication) {
        // Reuse launchEnvironment and its isolated TMC_APP_SHELL_UI_SESSION_ID.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func openRecommendations(in app: XCUIApplication, status: String, order: [Int]) {
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertTrue(app.scrollViews["discover.scroll"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        waitLabel(probe + "feedback", equals: status, in: app)
        waitOrder(order, in: app)
    }

    @MainActor
    private func waitOrder(_ ids: [Int], in app: XCUIApplication) {
        waitLabel(probe + "order", equals: ids.map { String($0) }.joined(separator: ","), in: app)
    }

    @MainActor
    private func show(_ element: XCUIElement, name: String, in app: XCUIApplication) {
        revealInViewport(element, name: "PR08-" + name, scroll: app.scrollViews["discover.scroll"],
                         in: app, attempts: 18, inset: app.buttons["discover.search.scan"])
    }

    @MainActor
    private func assertActionSize(_ action: XCUIElement) {
        XCTAssertGreaterThanOrEqual(action.frame.width, 44)
        XCTAssertGreaterThanOrEqual(action.frame.height, 44)
    }
}
