#if targetEnvironment(simulator)
import Foundation
import XCTest

final class YearInReviewCardUITests: AppShellUITestCase {
    private let club = ["The Movie Club", "Unser Jahr 2026", "Stand 30. September 2026", "Filme im Club · 5"]
    private let mine = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026", "Filme mit meinem Beitrag · 4"]
    private let month = "Stärkster Monat · März mit 3 Filmen"
    private let genre = "Häufigstes Genre · Thriller bei 3 Filmen"
    private let clubAverage = "Durchschnitt · 8,625 von 10 aus 8 Noten zu 3 Filmen"
    private let ownAverage = "Mein Durchschnitt · 7,667 von 10 aus 3 eigenen Noten zu 3 Filmen"
    private let titleLine = "Spitzenfilm · Flut"

    @MainActor
    func testClubContentNeedsIndividualChoicesAndResetsAfterClosing() {
        let app = launchStatistics()
        openReview(in: app)
        openCard(in: app)
        checkText(club + [month, genre], in: app)
        toggle("average", to: true, in: app)
        let fourth = app.buttons["yearInReview.card.title"]
        XCTAssertTrue(fourth.waitForExistence(timeout: 8))
        XCTAssertTrue(fourth.wait(for: \.isEnabled, toEqual: false, timeout: 8))
        XCTAssertFalse(fourth.isSelected)
        showText("limit", in: app)
        waitLabel("yearInReview.card.limit",
                  equals: "Drei Highlights gewählt. Wähle zuerst eines ab, um ein anderes aufzunehmen.", in: app)
        checkText(club + [month, genre, clubAverage], in: app)
        toggle("genre", to: false, in: app)
        XCTAssertTrue(app.staticTexts["yearInReview.card.limit"].waitForNonExistence(timeout: 8))
        checkTitleOffer(in: app)
        toggle("title", to: true, in: app)
        checkText(club + [month, clubAverage, titleLine], in: app)
        closeCard(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        openCard(in: app)
        checkText(club + [month, genre], in: app)
        closeCard(in: app)
    }

    @MainActor
    func testPersonalContentKeepsOnlyMyFigures() {
        let app = launchStatistics()
        openReview(in: app)
        showPersonal(in: app)
        openCard(in: app)
        checkText(mine + [month, genre], in: app)
        toggle("month", to: false, in: app)
        toggle("genre", to: false, in: app)
        checkText(mine, in: app)
        checkTitleOffer(in: app)
        toggle("title", to: true, in: app)
        checkText(mine + [titleLine], in: app)
        toggle("average", to: true, in: app)
        checkText(mine + [ownAverage, titleLine], in: app)
        closeCard(in: app)
        XCTAssertTrue(app.navigationBars["Mein Jahr"].waitForExistence(timeout: 8))
        checkProfile("A", selected: "A", in: app)
        checkVisible("personal.films", "4 Filme", in: app)
        openCard(in: app)
        checkText(mine + [month, genre], in: app)
        closeCard(in: app)
    }

    @MainActor
    func testProfileAndDataChangesDiscardActiveChoices() {
        let app = launchStatistics()
        openReview(in: app)
        showPersonal(in: app)
        openCard(in: app)
        toggle("average", to: true, in: app)
        checkText(mine + [month, genre, ownAverage], in: app)
        fixtureAction("year.selectB", in: app)
        assertReturned(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkProfile("B", selected: "B", in: app)
        openCard(in: app)
        checkTitleOffer(in: app)
        toggle("title", to: true, in: app)
        checkText(club + [month, genre, titleLine], in: app)
        fixtureAction("year.save", in: app)
        assertReturned(in: app)
        checkVisible("basis", "9 Zahlen aus 11 Beiträgen", in: app)
        openCard(in: app)
        checkText(club + [month, genre], in: app)
        closeCard(in: app)
    }

    @MainActor
    func testLargestTextKeepsChoicesAndReturnReachable() {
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
        openCard(in: app)
        toggle("month", to: false, in: app)
        toggle("average", to: true, in: app)
        checkTitleOffer(in: app, largeText: true)
        toggle("title", to: true, in: app)
        checkText(club + [genre, clubAverage, titleLine], in: app)
        closeCard(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
    }
}

extension YearInReviewCardUITests: YearInReviewUIFlow {}

extension YearInReviewUIFlow where Self: AppShellUITestCase {
    /// Full-width controls at accessibility sizes can intercept the initial drag.
    /// Use the same leading inset as the wrapped statistics measurements.
    @MainActor
    func visibleCardEntry(in app: XCUIApplication) -> XCUIElement {
        let review = app.scrollViews["yearInReview.scroll"]
        let button = app.buttons["yearInReview.card.open"]
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        revealForMeasurement(button, scroll: review, below: header, in: app,
                             attempts: 40, centerWrappedStats: true)
        XCTAssertTrue(button.isHittable)
        return button
    }
}

@MainActor
private extension YearInReviewCardUITests {
    func openCard(in app: XCUIApplication) {
        let button = visibleCardEntry(in: app)
        XCTAssertEqual(button.label, "Karte zusammenstellen")
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["shell.fixture.statsPathCount"].label, "1")
        for id in ["month", "genre", "average", "title"] {
            let choice = app.buttons["yearInReview.card.\(id)"]
            if !choice.exists { reach(choice, name: id, in: app) }
            XCTAssertTrue(choice.isEnabled)
            XCTAssertEqual(choice.isSelected, id == "month" || id == "genre")
        }
    }

    func toggle(_ id: String, to selected: Bool, in app: XCUIApplication) {
        let choice = app.buttons["yearInReview.card.\(id)"]
        reach(choice, name: id, in: app, forward: id != "month" && id != "genre")
        XCTAssertTrue(choice.isEnabled)
        XCTAssertEqual(choice.isSelected, !selected)
        XCTAssertGreaterThanOrEqual(choice.frame.height, 44)
        choice.tap()
        XCTAssertTrue(choice.wait(for: \.isSelected, toEqual: selected, timeout: 8))
    }

    func checkTitleOffer(in app: XCUIApplication, largeText: Bool = false) {
        showText("titleCandidate", in: app)
        waitLabel("yearInReview.card.titleCandidate", equals: "Flut", in: app)
        if largeText {
            // This single word uses body type. A regular-size rendering must fail here.
            XCTAssertGreaterThan(app.staticTexts["yearInReview.card.titleCandidate"].frame.height, 40)
        }
        showText("titleHint", in: app)
        waitLabel("yearInReview.card.titleHint",
                  equals: "Wenn du den Titel auswählst, steht er auf der Karte. Das kann etwas Persönliches verraten.",
                  in: app)
    }

    func checkText(_ lines: [String], in app: XCUIApplication) {
        showText("text", in: app)
        let preview = app.staticTexts["yearInReview.card.text"]
        // Some accessibility snapshots flatten line breaks. Compare every word, in order.
        XCTAssertEqual(preview.label.replacingOccurrences(of: "\n", with: " "), lines.joined(separator: " "))
        XCTAssertFalse(app.sheets.firstMatch.exists)
        XCTAssertFalse(app.buttons["Teilen"].exists)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertFalse(editor.textFields.firstMatch.exists)
        XCTAssertFalse(editor.textViews.firstMatch.exists)
    }

    func showText(_ id: String, in app: XCUIApplication, forward: Bool = true) {
        reach(app.staticTexts["yearInReview.card.\(id)"], name: id, in: app, forward: forward)
    }

    func reach(_ element: XCUIElement, name: String, in app: XCUIApplication, forward: Bool = true) {
        let scroll = app.scrollViews["yearInReview.card.scroll"]
        revealInViewport(element, name: name, scroll: scroll, in: app, attempts: 40, initiallyForward: forward)
        XCTAssertGreaterThanOrEqual(element.frame.minX, scroll.frame.minX - 1)
        XCTAssertLessThanOrEqual(element.frame.maxX, scroll.frame.maxX + 1)
    }

    func closeCard(in app: XCUIApplication) {
        let close = app.buttons["yearInReview.card.close"]
        reach(close, name: "Rückkehr", in: app, forward: false)
        XCTAssertEqual(close.label, "Zurück zum Rückblick")
        XCTAssertGreaterThanOrEqual(close.frame.height, 44)
        close.tap()
        assertReturned(in: app)
    }

    func assertReturned(in app: XCUIApplication) {
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForNonExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["yearInReview.card.text"].exists)
        XCTAssertTrue(app.scrollViews["yearInReview.scroll"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        assertYear("2026", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}
#endif
