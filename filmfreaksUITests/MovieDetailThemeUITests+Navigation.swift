import CoreGraphics
import XCTest

extension MovieDetailThemeUITests {
    @MainActor
    func testCollectionAndRecommendationsAtLargeType() {
        let app = launchCinema("driveIn", extra: [
            "-rating-ui-large-text", "-rating-ui-narrow-screen",
            "-rating-ui-reduce-transparency", "-rating-ui-detail-contrast"
        ])
        openDetail("Search", in: app)
        let list = app.scrollViews["search.detail.scroll"]
        let current = list.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Aktueller Film")).firstMatch
        let related = list.buttons["Lichter im Atelier"]
        for style in ["driveIn", "redCarpet"] {
            if style == "redCarpet" { inspectionAction("changeTheme", in: app) }
            checkHost(style, artwork: false, in: app)
            revealPart(current, in: app, returning: style == "redCarpet")
            XCTAssertTrue(list.staticTexts["Stadtgeschichten"].exists)
            XCTAssertLessThanOrEqual(current.frame.width, 320)
            attachScreenshot("TMC-Themes-PR08-\(style)-Reihe-320", in: app)
            revealPart(related, in: app)
            XCTAssertTrue(related.isEnabled)
            XCTAssertGreaterThanOrEqual(related.frame.height, 44)
            attachScreenshot("TMC-Themes-PR08-\(style)-Empfehlung-320", in: app)
        }
        // Search passes the isolated repository to its nested sheet.
        related.tap()
        let tagline = app.staticTexts.matching(NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", "search.detail.tagline", "Abendlicht im Atelier"
        )).firstMatch
        XCTAssertTrue(tagline.waitForExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Lichter im Atelier"].exists)
    }

    @MainActor
    func launchCinema(_ style: String, extra: [String]) -> XCUIApplication {
        launchDetails(extraArguments: [
            "-rating-ui-detail-theme", style, "-rating-ui-unknown-watched-date", "-rating-ui-reduce-motion"
        ] + extra)
    }

    @MainActor
    func checkHost(_ style: String, artwork: Bool, in app: XCUIApplication) {
        let palette = app.staticTexts["shell.fixture.theme.resolved"]
        let value = style == "driveIn" ? "driveIn-light" : "redCarpet-dark"
        XCTAssertTrue(palette.wait(for: \.label, toEqual: value, timeout: 6))
        let payload = app.staticTexts["movie.detail.fixture.payload"]
        let expected = artwork ? "910001-artwork" : "910001-empty"
        XCTAssertTrue(payload.wait(for: \.label, toEqual: expected, timeout: 8))
    }

    @MainActor
    func returnToGallery(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
    }

    /// Recompute the safe viewport after disclosure, dismissal or a density change.
    @MainActor
    func revealPart(_ element: XCUIElement, in app: XCUIApplication, returning: Bool = false,
                    file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch
        let bar = app.navigationBars.firstMatch
        let scroll = app.scrollViews.firstMatch
        var gesture = ShellViewportGesture()
        for _ in 0..<40 {
            let bounds = window.frame
            guard let area = ShellViewportGesture.visibleArea(window: bounds, scroll: scroll.frame,
                pinnedBottom: bar.exists ? bar.frame.maxY : bounds.minY, tabBar: nil) else { break }
            let frame = element.exists ? element.frame : .zero
            if SearchResultViewport.canHit(frame, in: area), element.isHittable { return }
            let step = gesture.next(in: area, target: frame, passedTarget: returning)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.15)
        }
        XCTFail("Ziel im Detail nicht erreichbar. \(element)", file: file, line: line)
    }
}
