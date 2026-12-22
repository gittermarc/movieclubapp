#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import UIKit
import XCTest

@MainActor
extension YearInReviewAcceptanceUITests {
    func enterFromFilteredStatistics() -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-year-in-review", "-shell-ui-year-posters",
                                          "-shell-ui-year-club-credits", "-shell-ui-year-ticket"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        waitTicketValue(app.staticTexts["stats.snapshot.state"], equals: "available")
        let scroll = statsScroll(in: app)
        let location = app.descendants(matching: .any).matching(identifier: "stats.filter.location").firstMatch
        revealInViewport(location, name: "Ort", scroll: scroll, in: app, attempts: 24).tap()
        let unspecified = app.buttons["Ohne Angabe"].firstMatch
        XCTAssertTrue(unspecified.waitForExistence(timeout: 8))
        unspecified.tap()
        checkLocation("Ohne Angabe", on: location)
        let period = app.buttons["stats.range.last30"]
        revealInViewport(period, name: "Zeitraum", scroll: scroll, in: app, attempts: 24).tap()
        waitTicketValue(period, equals: "Ausgewählt")
        waitLabel("shell.fixture.year.posterReads", equals: "0", in: app)
        openReview(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        return app
    }

    private func checkLocation(_ name: String, on element: XCUIElement) {
        let predicate = NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", name, name)
        let visible = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 8), .completed, name)
    }

    func rotate(_ orientation: UIDeviceOrientation, in app: XCUIApplication) {
        XCUIDevice.shared.orientation = orientation
        let expected = orientation.isLandscape ? "landscape" : "portrait"
        XCTAssertTrue(app.windows.firstMatch.wait(for: \.acceptanceWindowAspect, toEqual: expected, timeout: 8))
    }

    func verifyClubReturn(_ opening: UUID, in app: XCUIApplication) throws {
        let report = app.scrollViews["yearInReview.scroll"]
        revealInViewport(yearControl(in: app), name: "Jahreswahl", scroll: report, in: app,
                         attempts: 24, initiallyForward: false)
        selectYear("2025", in: app)
        checkVisible("cutoff", "Ganzes Jahr 2025", in: app)
        checkVisible("films", "4 Filme", in: app)
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            rotate(orientation, in: app)
            assertYear("2025", in: app)
            XCTAssertEqual(try openingID(in: app), opening)
        }
        selectTab("Club", rawValue: "club", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        returnToStatistics(personal: false, in: app)
    }

    func returnToStatistics(personal: Bool, in app: XCUIApplication) {
        let bar = app.navigationBars[personal ? "Mein Jahr" : "Unser Jahr"]
        XCTAssertTrue(bar.waitForExistence(timeout: 8))
        let named = bar.buttons.matching(NSPredicate(
            format: "label == %@ OR label == %@ OR label == %@ OR identifier == %@",
            "Statistiken", "Zurück", "Back", "BackButton")).firstMatch
        let back = named.exists ? named : bar.buttons.element(boundBy: 0)
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 8))
        back.tap()
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.scroll"].exists)
        // The narrow period can be empty, depending on the dashboard clock.
        // The period and location controls must still preserve the choices.
        let scroll = statsScroll(in: app)
        let location = app.descendants(matching: .any).matching(identifier: "stats.filter.location").firstMatch
        revealInViewport(location, name: "Ort", scroll: scroll, in: app, attempts: 24, initiallyForward: !personal)
        checkLocation(personal ? "Ohne Angabe" : "Alle Orte", on: location)
        let period = app.buttons[personal ? "stats.range.last30" : "stats.range.all"]
        revealInViewport(period, name: "Zeitraum", scroll: scroll, in: app, attempts: 24, initiallyForward: false)
        waitTicketValue(period, equals: "Ausgewählt")
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}

private extension XCUIElement {
    @objc dynamic var acceptanceWindowAspect: String {
        let bounds = frame
        guard !bounds.isEmpty, bounds.width != bounds.height else { return "pending" }
        return bounds.width > bounds.height ? "landscape" : "portrait"
    }
}
#endif
