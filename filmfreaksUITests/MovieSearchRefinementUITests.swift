import XCTest
import UIKit

final class MovieSearchRefinementUITests: AppShellLayoutUITestCase {
    @MainActor
    func testCompactHeaderSearchSortRotationAndTabRoundtripKeepTheirState() {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchSearch()
        let field = app.textFields["discover.search.field"]
        let scanner = app.buttons["discover.search.scan"]
        XCTAssertEqual(app.textFields.matching(identifier: "discover.search.field").count, 1)
        assertBelowContext(field, in: app)
        assertBelowContext(scanner, in: app)
        XCTAssertFalse(field.frame.intersects(scanner.frame))
        XCTAssertEqual(field.frame.midY, scanner.frame.midY, accuracy: 2)
        XCTAssertGreaterThanOrEqual(scanner.frame.height, 44)
        field.tap()
        field.typeText("New York\n")
        waitLabel("discover.search.count", equals: "8 von 16 Treffer", in: app)
        app.buttons["discover.search.sort"].tap()
        app.buttons["Titel Z–A"].tap()
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertEqual(field.value as? String, "New York")
            XCTAssertEqual(app.buttons["discover.search.sort"].value as? String, "Titel Z–A")
            XCTAssertEqual(app.textFields.matching(identifier: "discover.search.field").count, 1)
        }
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertEqual(field.value as? String, "New York")
        XCTAssertEqual(app.buttons["discover.search.sort"].value as? String, "Titel Z–A")
        for size in ["compact", "wide"] {
            fixtureAction("resize.\(size)", in: app)
            XCTAssertEqual(field.value as? String, "New York")
            XCTAssertEqual(app.textFields.matching(identifier: "discover.search.field").count, 1)
        }
        app.buttons["discover.search.clear"].tap()
        XCTAssertTrue(app.scrollViews["discover.shelf.popular"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testDirectBacklogUpdatesTheStillVisibleResultAndMenuCanMoveItToWatched() {
        let app = launchSearch()
        let field = app.textFields["discover.search.field"]
        field.tap()
        field.typeText("New York\n")
        let backlog = app.buttons["search.result.910010.backlog"]
        reveal(backlog, in: app)
        XCTAssertTrue(backlog.isEnabled)
        backlog.tap()
        let disabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: backlog)
        XCTAssertEqual(XCTWaiter.wait(for: [disabled], timeout: 5), .completed)
        XCTAssertTrue(backlog.label.contains("Im Backlog"))
        let menu = app.buttons["search.result.910010.menu"]
        reveal(menu, in: app)
        XCTAssertGreaterThanOrEqual(menu.frame.width, 44)
        XCTAssertGreaterThanOrEqual(menu.frame.height, 44)
        menu.tap()
        app.buttons["Zu „Gesehen“ hinzufügen"].tap()
        let watched = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "In „Gesehen“"), object: backlog)
        XCTAssertEqual(XCTWaiter.wait(for: [watched], timeout: 5), .completed)
        XCTAssertFalse(backlog.isEnabled)
        menu.tap()
        app.buttons["Details & Trailer"].tap()
        XCTAssertTrue(app.scrollViews["search.detail.scroll"].waitForExistence(timeout: 5),
                      searchDetailFailure(in: app))
    }

    @MainActor
    func testActiveDiscoveryCardAddsThroughTheSamePathAndIsFilteredFromItsShelf() {
        let app = launchSearch()
        let add = app.buttons["discover.movie.910010.backlog"]
        reveal(add, in: app)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        XCTAssertTrue(add.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["discover.movie.910011.backlog"].waitForExistence(timeout: 5))
        selectTab("Filme", rawValue: "movies", in: app)
        app.segmentedControls["content.list.mode"].buttons["Backlog"].tap()
        let title = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Ein außergewöhnlich langer Filmtitel")).firstMatch
        reveal(title, in: app)
        XCTAssertTrue(title.exists)
    }

    @MainActor
    func testLargeTextWrapsHeaderAndKeepsCompleteLongTitleAndActionsReachable() {
        let app = launchSearch(arguments: [
            "-shell-ui-search-viewport",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ])
        let field = app.textFields["discover.search.field"]
        let scan = app.buttons["discover.search.scan"]
        XCTAssertGreaterThanOrEqual(scan.frame.minY + 1, field.frame.maxY)
        field.tap()
        field.typeText("New York\n")
        let count = app.staticTexts["discover.search.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        let sort = app.buttons["discover.search.sort"]
        XCTAssertGreaterThanOrEqual(sort.frame.minY + 1, count.frame.maxY)
        XCTAssertFalse(sort.frame.intersects(count.frame))
        let details = app.buttons["search.result.910010.details"]
        revealFirstSearchResult(details, in: app)
        XCTAssertTrue(details.label.contains("Rückkehr nach Hause"))
        let add = app.buttons["search.result.910010.backlog"]
        revealFirstSearchResult(add, in: app)
        XCTAssertGreaterThanOrEqual(add.frame.height, 44)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        let accepted = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "Im Backlog"), object: add)
        XCTAssertEqual(XCTWaiter.wait(for: [accepted], timeout: 5), .completed)
    }

    @MainActor
    func testPaginationUsesTheSubmittedQueryAndAddsTheSecondPage() {
        let app = launchSearch()
        let field = app.textFields["discover.search.field"]
        field.tap()
        field.typeText("New York\n")
        let secondPage = app.buttons["search.result.910025.backlog"]
        reveal(secondPage, in: app)
        // The LazyVStack can remove the last result when we return to the count.
        XCTAssertTrue(secondPage.isHittable)
        XCTAssertTrue(secondPage.isEnabled)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "discover.search.paginationLoading").firstMatch.exists)
        let scroll = app.scrollViews["discover.results.scroll"]
        let count = app.staticTexts["discover.search.count"]
        for _ in 0..<20 {
            if count.exists && count.isHittable { break }
            scroll.swipeDown()
        }
        waitLabel("discover.search.count", equals: "16 von 16 Treffer", in: app)
        XCTAssertEqual(field.value as? String, "New York")
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "discover.search.loading").firstMatch.exists)
    }

    @MainActor
    func testDiscoveryShelfAnchorSurvivesTabChangesAndRotation() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchSearch()
        let shelf = app.scrollViews["discover.shelf.topRated"]
        reveal(shelf, in: app)
        shelf.swipeLeft()
        let visible = shelf.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@", ".details"))
            .allElementsBoundByIndex.first {
                $0.isHittable && $0.frame.intersection(shelf.frame).width > $0.frame.width / 2
            }
        let anchor = try XCTUnwrap(visible?.identifier)
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        let retained = app.buttons[anchor]
        XCTAssertTrue(retained.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(retained.frame.intersection(shelf.frame).width, 0)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(retained.exists)
        XCTAssertGreaterThan(retained.frame.intersection(shelf.frame).width, 0)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(retained.isHittable)
    }

    @MainActor
    private func launchSearch(arguments: [String] = []) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-discovery-refinement"] + arguments)
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertTrue(app.textFields["discover.search.field"].waitForExistence(timeout: 5))
        return app
    }
}
