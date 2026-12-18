#if targetEnvironment(simulator)
import Foundation
import XCTest

/// Each route starts with its own session and a single unrelated Backlog film.
/// The UUID is observed only after the actual card action has reached disk.
final class MovieRecommendationJourneyUITests: AcceptanceJourneyUITestCase {
    private let probe = "shell.fixture.recommendations."
    private let added = "shell.fixture.acceptance.addedID"
    private let store = "shell.fixture.acceptance.store"

    @MainActor
    func testBacklogActionKeepsItsMovieIDAndReplacementAcrossRelaunch() {
        let (app, movieID) = addFirstRecommendation()
        selectTab("Club", rawValue: "club", in: app)
        openDiscovery(in: app)
        checkPromotion(in: app, sourceCalls: "3")

        reopen(app)
        acceptanceStatus("addedID", equals: movieID, in: app)
        acceptanceStatus("backlogCount", equals: "2", in: app)
        openDiscovery(in: app)
        checkPromotion(in: app, sourceCalls: "0")
        waitLabel(probe + "quick", equals: "0", in: app)
        let shelf = app.scrollViews["discover.shelf.personalizedRecommendations"]
        let successor = shelf.buttons["discover.movie.951002.backlog"]
        show(successor, name: "Nachrücken", in: app)
        XCTAssertTrue(successor.isEnabled)
        XCTAssertFalse(shelf.buttons["discover.movie.951001.details"].exists)
    }

    @MainActor
    func testExplicitPollAdoptionUsesTheRecommendedMovieID() {
        let (app, movieID) = addFirstRecommendation()
        // The second process builds the date poll and the two ballots by
        // mutations, using the UUID in the reopened collection.
        reopen(app, preparePoll: true)
        waitForAcceptance(in: app)
        acceptanceStatus("addedID", equals: movieID, in: app)
        acceptanceStatus("optionMovieID", equals: movieID, in: app)
        acceptanceStatus("chosenID", equals: "none", in: app)
        acceptanceAction("polls", in: app)
        let poll = app.buttons["movieNight.polls.row.\(acceptanceFilmPollID)"]
        reveal(poll, in: app)
        poll.tap()
        let open = app.buttons["movieNight.filmPoll.openFinalization"]
        reveal(open, in: app)
        open.tap()
        let option = app.buttons["movieNight.filmPoll.finalize.option.\(acceptanceFilmOptionID)"]
        reveal(option, in: app)
        XCTAssertTrue(option.label.contains("Blaue Stunde"))
        XCTAssertTrue(option.isEnabled)
        option.tap()
        let confirm = app.buttons["movieNight.filmPoll.finalize.confirm"]
        reveal(confirm, in: app)
        XCTAssertTrue(confirm.isEnabled)
        confirm.tap()
        let apply = app.buttons["Diesen Film festlegen"]
        XCTAssertTrue(apply.waitForExistence(timeout: 5))
        apply.tap()
        let finished = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Fertig"),
                                                 object: confirm)
        XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 8), .completed)
        acceptanceStatus("chosenID", equals: movieID, in: app)

        reopen(app)
        waitForAcceptance(in: app)
        acceptanceStatus("chosenID", equals: movieID, in: app)
        acceptanceStatus("optionMovieID", equals: movieID, in: app)
        acceptanceStatus("addedID", equals: movieID, in: app)
        acceptanceStatus("backlogCount", equals: "2", in: app)
    }

    @MainActor
    private func addFirstRecommendation() -> (XCUIApplication, String) {
        let app = launchShell(arguments: ["-shell-ui-recommendations", "-shell-ui-recommendations-journey"])
        acceptanceStatus("backlogCount", equals: "1", in: app)
        acceptanceStatus("addedID", equals: "none", in: app)
        openDiscovery(in: app)
        waitLabel(probe + "order", equals: order(start: 951_001), in: app)
        let shelf = app.scrollViews["discover.shelf.personalizedRecommendations"]
        let reason = shelf.staticTexts["discover.club.951001.reason"]
        show(reason, name: "Quellen", in: app)
        XCTAssertEqual(reason.label, "Vorgeschlagen zu „Nachtzug“ und „Morgenrot“")
        let add = shelf.buttons["discover.movie.951001.backlog"]
        show(add, name: "Backlog", in: app)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        acceptanceStatus("backlogCount", equals: "2", in: app)
        waitLabel(probe + "quick", equals: "1", in: app)
        checkPromotion(in: app, sourceCalls: "3")
        XCTAssertTrue(add.waitForNonExistence(timeout: 5))
        let saved = app.staticTexts[added]
        let written = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", "none"), object: saved)
        XCTAssertEqual(XCTWaiter.wait(for: [written], timeout: 8), .completed)
        let id = saved.label
        XCTAssertNotNil(UUID(uuidString: id))
        XCTAssertNotEqual(id, acceptanceMovieID)
        return (app, id)
    }

    @MainActor
    private func checkPromotion(in app: XCUIApplication, sourceCalls: String) {
        waitLabel(probe + "order", equals: order(start: 951_002), in: app)
        waitLabel(probe + "requests", equals: sourceCalls, in: app)
    }

    private func order(start: Int) -> String {
        (0..<12).map { String(start + $0) }.joined(separator: ",")
    }

    @MainActor
    private func openDiscovery(in app: XCUIApplication) {
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertTrue(app.scrollViews["discover.scroll"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
    }

    @MainActor
    private func show(_ element: XCUIElement, name: String, in app: XCUIApplication) {
        revealInViewport(element, name: "PR11-" + name, scroll: app.scrollViews["discover.scroll"],
                         in: app, attempts: 18, inset: app.buttons["discover.search.scan"])
    }

    @MainActor
    private func reopen(_ app: XCUIApplication, preparePoll: Bool = false) {
        let previous = app.staticTexts[store].label
        XCTAssertNotNil(UUID(uuidString: previous))
        app.terminate()
        if preparePoll { app.launchArguments += ["-abschluss-acceptance", "film-selection"] }
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[store].waitForExistence(timeout: 5))
        XCTAssertNotEqual(app.staticTexts[store].label, previous)
    }
}
#endif
