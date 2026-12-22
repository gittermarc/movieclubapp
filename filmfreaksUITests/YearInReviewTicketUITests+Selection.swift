#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension YearInReviewTicketUITests {
    enum Source { case denied, allowed, missing, held }

    func openTicket(_ source: Source, personal: Bool = false) -> XCUIApplication {
        let mode = source == .missing ? "-shell-ui-year-missing" : "-shell-ui-year-posters"
        var options = ["-shell-ui-year-in-review", mode]
        if source != .denied { options.append("-shell-ui-year-ticket") }
        if source == .held {
            options += ["-shell-ui-year-ticket-hold", "-UIPreferredContentSizeCategoryName",
                        "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        let app = launchShell(arguments: options)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitTicketValue(app.staticTexts["stats.snapshot.state"], equals: "available")
        openReview(in: app)
        if source == .denied {
            _ = reportAction("start", in: app)
            let montage = app.descendants(matching: .any).matching(identifier: "yearInReview.story.montage")
            XCTAssertTrue(montage.firstMatch.waitForExistence(timeout: 8))
            waitForPosters(5, of: 5, on: montage.firstMatch)
        }
        if personal { showPersonal(in: app) }
        visibleCardEntry(in: app).tap()
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForExistence(timeout: 8))
        assertNoTicket(in: app)
        XCTAssertFalse(coverRow(in: app).exists)
        let candidate = app.staticTexts["yearInReview.card.titleCandidate"]
        revealTicket(candidate, in: app)
        XCTAssertEqual(candidate.label, "Flut")
        if source == .held { XCTAssertGreaterThan(candidate.frame.height, 40) }
        return app
    }
}

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func revealTicket(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["yearInReview.card.scroll"]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(element, scroll: scroll, below: header, in: app, centerWrappedStats: true)
    }

    func pressTicket(_ id: String, in app: XCUIApplication) {
        let button = app.buttons["yearInReview.card." + id]
        revealTicket(button, in: app)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.isEnabled && button.isHittable)
        button.tap()
    }

    func toggleHighlight(_ id: String, to selected: Bool, in app: XCUIApplication) {
        let choice = app.buttons["yearInReview.card." + id]
        XCTAssertTrue(choice.waitForExistence(timeout: 8))
        XCTAssertEqual(choice.isSelected, !selected)
        pressTicket(id, in: app)
        XCTAssertTrue(choice.wait(for: \.isSelected, toEqual: selected, timeout: 8))
    }

    func chooseTitle(in app: XCUIApplication) {
        XCTAssertFalse(coverRow(in: app).exists)
        toggleHighlight("title", to: true, in: app)
        XCTAssertTrue(coverRow(in: app).waitForExistence(timeout: 8))
        assertNoTicket(in: app)
    }

    func coverRow(in app: XCUIApplication) -> XCUIElement {
        app.switches.matching(identifier: "yearInReview.card.cover").firstMatch
    }

    /// SwiftUI can expose both a switch row and its nested native toggle.
    @discardableResult
    func checkCover(_ selected: Bool, enabled: Bool = true, in app: XCUIApplication) -> XCUIElement {
        let row = coverRow(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        XCTAssertEqual(row.label, "Filmcover hinzufügen")
        let leaf = row.switches.count == 1 ? row.switches.firstMatch : row
        waitTicketValue(leaf, equals: selected ? "1" : "0")
        XCTAssertEqual(leaf.isEnabled, enabled)
        return leaf
    }

    func chooseCover(_ selected: Bool, in app: XCUIApplication) {
        let control = checkCover(!selected, in: app)
        revealTicket(control, in: app)
        XCTAssertTrue(control.isHittable)
        control.tap()
        checkCover(selected, in: app)
        assertNoTicket(in: app)
    }

    func checkPermission(granted: Bool, in app: XCUIApplication) {
        checkCover(false, enabled: granted, in: app)
        let message = granted
            ? "Das Cover verrät, um welchen Film es geht. Es wird nur aus den lokalen Bildern übernommen."
            : "Für dieses Cover fehlt die Freigabe zur Weitergabe. Der Kinosaal bleibt dein Motiv."
        let hint = "yearInReview.card.coverHint"
        revealTicket(app.staticTexts[hint], in: app)
        waitLabel(hint, equals: message, in: app)
    }
}
#endif
