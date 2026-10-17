import XCTest

class MovieDetailHierarchyUITestCase: RatingFlowUITestCase {
    let longMovieTitle = "Die außergewöhnlich lange Reise durch eine Stadt voller vergessener Filmgeschichten und unerwarteter Begegnungen"

    @MainActor
    func launchDetails(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-rating-draft-ui-test", "-rating-ui-detail-hierarchy"] + extraArguments
        app.launchEnvironment["TMC_RATING_DRAFT_UI_SESSION_ID"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 8))
        return app
    }

    @MainActor
    func openDetail(_ route: String, in app: XCUIApplication) {
        app.buttons["movie.detail.fixture.open\(route)"].tap()
        XCTAssertTrue(app.staticTexts["movie.metadata.hero.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    func detailReveal(_ element: XCUIElement, in app: XCUIApplication) {
        let scrollView = app.scrollViews.firstMatch
        for _ in 0..<18 {
            if element.exists && element.isHittable { return }
            scrollView.swipeUp()
        }
        for _ in 0..<22 {
            if element.exists && element.isHittable { return }
            scrollView.swipeDown()
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
    }

    @MainActor
    func inspectionAction(_ action: String, in app: XCUIApplication) {
        let menu = app.buttons["movie.detail.fixture.inspector"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        let button = app.buttons["movie.detail.fixture.\(action)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == YES"), object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 5), .completed)
        button.tap()
    }

    @MainActor
    func assertInspection(_ expected: String, in app: XCUIApplication) {
        let menu = app.buttons["movie.detail.fixture.inspector"]
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: menu)
        XCTAssertEqual(XCTWaiter.wait(for: [matches], timeout: 5), .completed)
    }

    @MainActor
    func closeExternalDestination(in app: XCUIApplication) {
        let close = app.buttons["movie.detail.fixture.destination.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func attachScreenshot(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
