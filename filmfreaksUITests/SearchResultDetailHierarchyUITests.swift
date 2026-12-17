import CoreGraphics
import XCTest

final class SearchResultDetailHierarchyUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testSearchPreservesAddMembershipAndDoesNotOfferRatingForUnaddedMovie() {
        let app = launchDetails()
        openDetail("Search", in: app)
        XCTAssertEqual(app.scrollViews.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", "Filmgeschichten")).count, 1)
        XCTAssertFalse(app.buttons["rating.editor.open"].exists)
        let watched = app.buttons["search.detail.add.watched"]
        detailReveal(watched, in: app)
        watched.tap()
        XCTAssertTrue(app.staticTexts["movie.detail.fixture.ready"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.watchedCount"].label, "Gesehen: 3")
        openDetail("Search", in: app)
        let membership = app.staticTexts["search.detail.membership"]
        detailReveal(membership, in: app)
        XCTAssertTrue(membership.label.contains("Gesehen"))
        XCTAssertFalse(app.buttons["search.detail.add.watched"].isEnabled)
        XCTAssertFalse(app.buttons["search.detail.add.backlog"].isEnabled)
    }

    @MainActor
    func testSearchPersonTrailerProviderAndCountryUseTheirActualRoutesOffline() {
        let app = launchDetails()
        openDetail("Search", in: app)
        let cast = app.buttons["movie.detail.disclosure.cast"]
        revealSearchAction(cast, in: app)
        XCTAssertEqual(cast.value as? String, "Eingeklappt")
        cast.tap()
        XCTAssertEqual(cast.value as? String, "Ausgeklappt")
        let person = app.buttons["movie.detail.person.910100"]
        revealSearchAction(person, in: app)
        XCTAssertTrue(person.isEnabled)
        XCTAssertTrue(person.label.contains("Die Restauratorin"))
        XCTAssertFalse(cast.frame.intersects(person.frame))
        person.tap()
        let personDestination = app.descendants(matching: .any).matching(identifier: "movie.detail.fixture.personDestination").firstMatch
        XCTAssertTrue(personDestination.waitForExistence(timeout: 5))
        XCTAssertTrue(personDestination.label.contains("910100"))
        XCTAssertTrue(personDestination.label.contains("Die Restauratorin"))
        closeExternalDestination(in: app)
        let trailer = app.buttons["movie.detail.trailer.open"]
        revealSearchAction(trailer, in: app)
        trailer.tap()
        let trailerDestination = app.descendants(matching: .any).matching(identifier: "movie.detail.fixture.trailerDestination").firstMatch
        XCTAssertTrue(trailerDestination.waitForExistence(timeout: 5))
        XCTAssertTrue(trailerDestination.label.contains("fixture-trailer"))
        closeExternalDestination(in: app)
        let country = app.buttons["search.detail.providers.country"]
        revealSearchAction(country, in: app)
        country.tap()
        XCTAssertTrue(app.navigationBars["Streaming-Land"].waitForExistence(timeout: 5))
        let automatic = app.buttons["providers.region.automatic"]
        XCTAssertTrue(automatic.waitForExistence(timeout: 5))
        XCTAssertTrue(automatic.label.hasPrefix("Automatisch"))
        XCTAssertTrue(automatic.isHittable)
        automatic.tap()
        XCTAssertTrue(app.navigationBars["Streaming-Land"].waitForNonExistence(timeout: 5))
        let providerLink = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Mehr Infos")).firstMatch
        revealSearchAction(providerLink, in: app)
        providerLink.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["movie.detail.fixture.openedURL"].label, "https://example.invalid/streaming")
    }

    @MainActor
    private func revealSearchAction(_ action: XCUIElement, in app: XCUIApplication,
                                    file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch
        let list = app.scrollViews["search.detail.scroll"]
        let bar = app.navigationBars.firstMatch
        var gesture = ShellViewportGesture()
        var passed = false
        var lastDirection: Bool?
        // Same budget as detailReveal. Recompute the position when the
        // disclosure expands and when a destination returns to the detail.
        let attempts = 18 + 22
        for attempt in 0..<(attempts + 1) {
            guard window.exists, list.exists else { break }
            let bounds = window.frame
            let top = bar.exists ? bar.frame.maxY : bounds.minY
            guard let area = ShellViewportGesture.visibleArea(
                window: bounds, scroll: list.frame, pinnedBottom: top, tabBar: nil
            ) else { break }
            let target = action.exists ? action.frame : CGRect.zero
            let visible = SearchResultViewport.canHit(target, in: area)
            let hittable = visible && action.isHittable
            print("TMC-PR02-FIX05 Suchdetail Schritt=\(attempt) Fläche=\(area) Ziel=\(target) "
                  + "sichtbar=\(visible) antippbar=\(hittable)")
            if !target.isEmpty {
                if hittable { return }
                lastDirection = target.midY >= area.midY
            } else if let forward = lastDirection {
                passed = forward
                lastDirection = nil
            } else if attempt == 18 {
                passed = true
            }
            guard attempt < attempts else { break }
            let step = gesture.next(in: area, target: target, passedTarget: passed)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        }
        if app.state == .runningForeground {
            let evidence = XCTAttachment(screenshot: app.screenshot())
            evidence.name = "PR02-Suchdetail"
            evidence.lifetime = .deleteOnSuccess
            add(evidence)
        }
        XCTAssertTrue(action.exists, file: file, line: line)
        XCTAssertTrue(action.isHittable, file: file, line: line)
        XCTFail("Aktion außerhalb der sichtbaren Suchdetails.", file: file, line: line)
    }

    @MainActor
    func testSearchDisclosuresDoNotChangeCollectionRatingsOrDrafts() {
        let app = launchDetails(extraArguments: ["-rating-ui-seeded-criteria", "-rating-ui-large-text", "-rating-ui-narrow-screen"])
        openDetail("Search", in: app)
        inspectionAction("capture", in: app)
        for id in ["search.detail.overview.toggle", "movie.detail.disclosure.facts", "movie.detail.disclosure.cast", "movie.detail.disclosure.keywords"] {
            let disclosure = app.buttons[id]
            detailReveal(disclosure, in: app)
            disclosure.tap()
        }
        inspectionAction("compare", in: app)
        assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
        let add = app.buttons["search.detail.add.watched"]
        detailReveal(add, in: app)
        XCTAssertTrue(add.isHittable)
        attachScreenshot("Suche-320-grosse-Schrift-Aktionen", in: app)
    }
}
