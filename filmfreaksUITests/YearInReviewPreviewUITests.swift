#if targetEnvironment(simulator)
import Foundation
import XCTest

final class YearInReviewPreviewUITests: AppShellUITestCase {
    private let highlights = [
        "Stärkster Monat · März mit 3 Filmen",
        "Häufigstes Genre · Thriller bei 3 Filmen"
    ]

    @MainActor
    func testLargestTextKeepsClubPreviewAndCorrectionReachable() {
        let app = openEditor(personal: false)
        let club = ["The Movie Club", "Unser Jahr 2026", "Stand 30. September 2026",
                    "Filme im Club · 5"] + highlights
        checkLargeType(in: app)
        press("title", in: app, selectedBefore: false)
        generate(club + ["Spitzenfilm · Flut"], in: app)

        press("edit", in: app, forward: false)
        XCTAssertTrue(app.staticTexts["yearInReview.card.ready"].waitForNonExistence(timeout: 8))
        press("title", in: app, selectedBefore: true)
        generate(club, in: app)
        closePreview(in: app, heading: "Unser Jahr")
    }

    @MainActor
    func testLargestTextKeepsPersonalPreviewAndReturnReachable() {
        let app = openEditor(personal: true)
        let mine = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026",
                    "Filme mit meinem Beitrag · 4"] + highlights
        press("average", in: app, selectedBefore: false)
        checkLargeType(in: app)
        generate(mine + ["Mein Durchschnitt · 7,667 von 10 aus 3 eigenen Noten zu 3 Filmen"], in: app)
        closePreview(in: app, heading: "Mein Jahr")
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
    }

    @MainActor
    func testLargestTextPreservesTheStoryChoiceUntilTheEditorCloses() {
        let app = openEditor(personal: false)
        let club = ["The Movie Club", "Unser Jahr 2026", "Stand 30. September 2026",
                    "Filme im Club · 5"] + highlights
        checkLargeType(in: app)
        chooseGeometry(.story, from: .card, in: app)
        captureGeometry("Formatwahl", in: app)
        generate(club, geometry: .story, in: app) {
            captureGeometry("Story-AX5", in: app)
        }
        press("edit", in: app, forward: false)
        XCTAssertTrue(app.staticTexts["yearInReview.card.ready"].waitForNonExistence(timeout: 8))
        checkGeometry(.story, in: app)
        press("title", in: app, selectedBefore: false)
        checkGeometry(.story, in: app)
        generate(club + ["Spitzenfilm · Flut"], geometry: .story, in: app)
        closePreview(in: app, heading: "Unser Jahr")
        visibleCardEntry(in: app).tap()
        checkGeometry(.card, in: app)
        XCTAssertFalse(app.buttons["yearInReview.card.title"].isSelected)
        generate(club, in: app)
        closePreview(in: app, heading: "Unser Jahr")
    }
}

extension YearInReviewPreviewUITests: YearInReviewUIFlow {}

@MainActor
private extension YearInReviewPreviewUITests {
    func openEditor(personal: Bool) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-year-in-review", "-UIPreferredContentSizeCategoryName",
                                          "UICTContentSizeCategoryAccessibilityXXXL"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        let status = app.staticTexts["stats.snapshot.state"]
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "available"),
                                              object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 8), .completed)
        openReview(in: app)
        if personal { showPersonal(in: app) }
        visibleCardEntry(in: app).tap()
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["yearInReview.card.ready"].exists)
        return app
    }

    func checkLargeType(in app: XCUIApplication) {
        let title = app.staticTexts["yearInReview.card.titleCandidate"]
        reach(title, name: "Titelvorschlag", in: app)
        XCTAssertEqual(title.label, "Flut")
        // A single short word in body type distinguishes the largest setting from regular text.
        XCTAssertGreaterThan(title.frame.height, 40)
    }

    func generate(_ expected: [String], geometry: YearInReviewGeometryUI = .card,
                  in app: XCUIApplication, onReady: () -> Void = {}) {
        checkGeometry(geometry, in: app)
        let ready = app.staticTexts["yearInReview.card.ready"]
        XCTAssertFalse(ready.exists)
        press("preview", in: app)
        XCTAssertTrue(ready.waitForExistence(timeout: 8))
        reach(ready, name: "Bildvorschau", in: app)
        checkReadyGeometry(geometry, in: app)
        onReady()
        let scroll = app.scrollViews["yearInReview.card.scroll"]
        let groups = scroll.descendants(matching: .any).matching(identifier: "yearInReview.card.previewContent")
        XCTAssertEqual(groups.count, 1)
        let content = groups.firstMatch
        XCTAssertTrue(content.staticTexts["yearInReview.card.ready"].exists)
        XCTAssertFalse(content.images.firstMatch.exists)
        XCTAssertFalse(app.buttons["yearInReview.card.preview"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.card.titleCandidate"].exists)
        reach(app.buttons["yearInReview.card.edit"], name: "Korrektur", in: app)
        let text = app.staticTexts["yearInReview.card.text"]
        reach(text, name: "Vollständiger Kartentext", in: app)
        XCTAssertEqual(text.label.replacingOccurrences(of: "\n", with: " "), expected.joined(separator: " "))
        XCTAssertEqual(scroll.staticTexts.matching(identifier: "yearInReview.card.text").count, 1)
        // Check the whole approved content, independent of system scroll indicators.
        XCTAssertEqual(content.staticTexts.matching(identifier: "yearInReview.card.text").count, 1)
        XCTAssertFalse(content.images.firstMatch.exists)
        XCTAssertEqual(scroll.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", text.label)).count, 1)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        XCTAssertFalse(app.buttons["Teilen"].exists)
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
    }

    func press(_ id: String, in app: XCUIApplication, selectedBefore: Bool? = nil, forward: Bool = true) {
        let button = app.buttons["yearInReview.card.\(id)"]
        reach(button, name: id, in: app, forward: forward)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.isEnabled)
        if let selectedBefore { XCTAssertEqual(button.isSelected, selectedBefore) }
        button.tap()
        if let selectedBefore {
            XCTAssertTrue(button.wait(for: \.isSelected, toEqual: !selectedBefore, timeout: 8))
        }
    }

    func reach(_ element: XCUIElement, name: String, in app: XCUIApplication, forward: Bool = true) {
        let scroll = app.scrollViews["yearInReview.card.scroll"]
        revealInViewport(element, name: name, scroll: scroll, in: app, attempts: 40, initiallyForward: forward)
        XCTAssertGreaterThanOrEqual(element.frame.minX, scroll.frame.minX - 1)
        XCTAssertLessThanOrEqual(element.frame.maxX, scroll.frame.maxX + 1)
    }

    func closePreview(in app: XCUIApplication, heading: String) {
        press("close", in: app)
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForNonExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["yearInReview.card.ready"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.card.text"].exists)
        XCTAssertTrue(app.navigationBars[heading].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        assertYear("2026", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}
#endif
