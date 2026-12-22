#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

final class YearInReviewShareUITests: AppShellUITestCase {
    @MainActor
    func testClubSharesOnlyTheCheckedPreviewAtLargestText() {
        let app = openReviewAtLargestText()
        checkLocalShare(in: app, heading: "Unser Jahr 2026", count: "Filme im Club · 5")
    }

    @MainActor
    func testPersonalSharesOnlyTheCheckedPreviewAtLargestText() {
        let app = openReviewAtLargestText()
        showPersonal(in: app)
        checkLocalShare(in: app, heading: "Mein Jahr 2026", count: "Filme mit meinem Beitrag · 4")
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
    }

    @MainActor
    func testSharingAStoryThenACardRequiresTwoCheckedPreviewsAtLargestText() {
        let app = openReviewAtLargestText()
        checkLocalShare(in: app, heading: "Unser Jahr 2026", count: "Filme im Club · 5", geometry: .story)
        let text = app.staticTexts["yearInReview.card.text"]
        let approved = text.label
        chooseGeometry(.card, from: .story, in: app)
        button("preview", in: app).tap()
        checkReadyGeometry(.card, in: app)
        XCTAssertEqual(text.label, approved)
        XCTAssertFalse(app.staticTexts["yearInReview.card.localReceipt"].exists)
        button("share", in: app).tap()
        waitLabel("yearInReview.card.localReceipt", equals: "PNG lokal geprüft", in: app)
        checkReadyGeometry(.card, in: app)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
    }
}

extension YearInReviewShareUITests: YearInReviewUIFlow {}

@MainActor
private extension YearInReviewShareUITests {
    func openReviewAtLargestText() -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-year-in-review", "-UIPreferredContentSizeCategoryName",
                                          "UICTContentSizeCategoryAccessibilityXXXL"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        let status = app.staticTexts["stats.snapshot.state"]
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "available"),
                                               object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 8), .completed)
        openReview(in: app)
        return app
    }

    func checkLocalShare(in app: XCUIApplication, heading: String, count: String,
                         geometry: YearInReviewGeometryUI = .card) {
        visibleCardEntry(in: app).tap()
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        let ready = app.staticTexts["yearInReview.card.ready"]
        let receipt = app.staticTexts["yearInReview.card.localReceipt"]
        let share = app.buttons["yearInReview.card.share"]
        XCTAssertFalse(ready.exists)
        XCTAssertFalse(share.exists)
        XCTAssertFalse(receipt.exists)

        let candidate = app.staticTexts["yearInReview.card.titleCandidate"]
        revealInEditor(candidate, in: app)
        XCTAssertGreaterThan(candidate.frame.height, 40)
        if geometry == .story { chooseGeometry(.story, from: .card, in: app) }
        checkGeometry(geometry, in: app)
        button("preview", in: app).tap()
        XCTAssertTrue(ready.waitForExistence(timeout: 8))
        checkReadyGeometry(geometry, in: app)
        let readback = app.staticTexts["yearInReview.card.text"]
        revealInEditor(readback, in: app)
        let expected = ["The Movie Club", heading, "Stand 30. September 2026", count,
                        "Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"]
        XCTAssertEqual(readback.label.replacingOccurrences(of: "\n", with: " "), expected.joined(separator: " "))

        let action = button("share", in: app, forward: false)
        XCTAssertEqual(action.label, "Karte teilen")
        XCTAssertEqual(editor.buttons.matching(identifier: "yearInReview.card.share").count, 1)
        XCTAssertFalse(receipt.exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        action.tap()

        // The isolated receiver publishes this only after checking the exact preview bytes.
        waitLabel("yearInReview.card.localReceipt", equals: "PNG lokal geprüft", in: app)
        XCTAssertEqual(editor.staticTexts.matching(identifier: "yearInReview.card.localReceipt").count, 1)
        XCTAssertTrue(ready.exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        button("edit", in: app, forward: false).tap()
        XCTAssertTrue(ready.waitForNonExistence(timeout: 8))
        XCTAssertFalse(share.exists)
        XCTAssertFalse(receipt.exists)
        checkGeometry(geometry, in: app)
        XCTAssertTrue(editor.exists)
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }

    func button(_ id: String, in app: XCUIApplication, forward: Bool = true) -> XCUIElement {
        let button = app.buttons["yearInReview.card.\(id)"]
        let editor = app.scrollViews["yearInReview.card.scroll"]
        _ = revealInViewport(button, name: id, scroll: editor, in: app, attempts: 40,
                             initiallyForward: forward)
        XCTAssertGreaterThanOrEqual(button.frame.minX, editor.frame.minX - 1)
        XCTAssertLessThanOrEqual(button.frame.maxX, editor.frame.maxX + 1)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.isEnabled)
        XCTAssertTrue(button.isHittable)
        return button
    }

    func revealInEditor(_ element: XCUIElement, in app: XCUIApplication) {
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(element, scroll: app.scrollViews["yearInReview.card.scroll"],
                             below: header, in: app, attempts: 40, centerWrappedStats: true)
    }
}
#endif
