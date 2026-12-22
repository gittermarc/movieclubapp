#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

/// One isolated shell and two distinct entries. The test only reads the
/// fixture's status. All navigation and choices use the real controls.
final class YearInReviewJourneyUITests: AppShellUITestCase {
    @MainActor
    func testClubToPersonalCardAndFreshStatisticsEntryUseTheSameHistory() throws {
        let app = launchShell(arguments: ["-shell-ui-year-in-review"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        let club = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(club.waitForExistence(timeout: 8))
        let entry = app.buttons["shell.club.yearInReview"]
        revealInViewport(entry, name: "Rückblick im Club", scroll: club, in: app, attempts: 40)
        XCTAssertTrue(entry.wait(for: \.isEnabled, toEqual: true, timeout: 8))
        XCTAssertTrue(entry.isHittable)
        entry.tap()
        waitLabel("shell.fixture.selectedTab", equals: "stats", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        let first = try opening(in: app)

        choose("2025", in: app)
        checkVisible("cutoff", "Ganzes Jahr 2025", in: app)
        checkVisible("films", "4 Filme", in: app)
        choose("2026", in: app)
        showPersonal(in: app)
        checkProfile("A", selected: "A", in: app)
        checkVisible("personal.films", "4 Filme", in: app)
        checkVisible("personal.average", "7,667 von 10", in: app)
        // The full 2025 total includes Eis. The comparison ends in September.
        checkVisible("comparison.previous.range", "1. Januar bis 30. September 2025", in: app)
        checkVisible("comparison.previous.films", "3 Filme mit deinem Beitrag", in: app)
        checkVisible("comparison.average", "Du hast im Schnitt 0,667 Punkte höher bewertet.", in: app)
        checkCard(personal: true, in: app)
        XCTAssertEqual(try opening(in: app), first)
        checkCard(personal: true, geometry: .story, in: app)
        XCTAssertEqual(try opening(in: app), first)

        returnToStatistics(in: app)
        openReview(in: app)
        XCTAssertNotEqual(try opening(in: app), first)
        checkClub(year: "2026", films: "5 Filme", in: app)
        checkVisible("comparison.selected.average", "8,625 von 10", in: app)
        checkCard(personal: false, in: app)
        waitLabel("shell.fixture.year.selected", equals: "A", in: app)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
    }
}

extension YearInReviewJourneyUITests: YearInReviewUIFlow {}

@MainActor
private extension YearInReviewJourneyUITests {
    func opening(in app: XCUIApplication) throws -> UUID {
        waitLabel("shell.fixture.statsPathCount", equals: "1", in: app)
        let value = try XCTUnwrap(app.staticTexts["shell.fixture.statsPathCount"].value as? String)
        return try XCTUnwrap(UUID(uuidString: value))
    }

    func choose(_ year: String, in app: XCUIApplication) {
        revealInViewport(yearControl(in: app), name: "Jahreswahl", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24, initiallyForward: false)
        selectYear(year, in: app)
    }

    func returnToStatistics(in app: XCUIApplication) {
        let bar = app.navigationBars["Mein Jahr"]
        XCTAssertTrue(bar.waitForExistence(timeout: 8))
        let named = bar.buttons.matching(NSPredicate(
            format: "label == %@ OR label == %@ OR label == %@ OR identifier == %@",
            "Statistiken", "Zurück", "Back", "BackButton")).firstMatch
        let back = named.exists ? named : bar.buttons.element(boundBy: 0)
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 8))
        back.tap()
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
    }

    func checkCard(personal: Bool, geometry: YearInReviewGeometryUI = .card, in app: XCUIApplication) {
        // The entry precedes the comparison. A lazy snapshot may not
        // contain a frame for it until we scroll back towards the header.
        let entry = app.buttons["yearInReview.card.open"]
        revealInViewport(entry, name: "Kartenauswahl", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 40, initiallyForward: false)
        visibleCardEntry(in: app).tap()
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        let receipt = app.staticTexts["yearInReview.card.localReceipt"]
        XCTAssertFalse(receipt.exists)
        XCTAssertFalse(app.buttons["yearInReview.card.share"].exists)
        checkGeometry(.card, in: app)
        let average = editorButton("average", in: app)
        XCTAssertFalse(average.isSelected)
        if personal {
            average.tap()
            XCTAssertTrue(average.wait(for: \.isSelected, toEqual: true, timeout: 8))
        }
        if geometry == .story { chooseGeometry(.story, from: .card, in: app) }
        editorButton("preview", in: app).tap()
        let ready = app.staticTexts["yearInReview.card.ready"]
        XCTAssertTrue(ready.waitForExistence(timeout: 8))
        checkReadyGeometry(geometry, in: app)
        if geometry == .story {
            XCTAssertEqual(app.staticTexts["yearInReview.card.motif"].label, "Motiv mit Kinosaal")
            revealInViewport(ready, name: "Hochformat", scroll: editor, in: app, attempts: 40)
            captureGeometry("Story-Kinosaal", in: app)
            revealTicketStub(in: app)
            captureGeometry("Abriss-Kinosaal", in: app)
        }
        let text = app.staticTexts["yearInReview.card.text"]
        revealInViewport(text, name: "Kartentext", scroll: editor, in: app, attempts: 40)
        var lines = ["The Movie Club", personal ? "Mein Jahr 2026" : "Unser Jahr 2026",
                     "Stand 30. September 2026", personal ? "Filme mit meinem Beitrag · 4" : "Filme im Club · 5",
                     "Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"]
        if personal { lines.append("Mein Durchschnitt · 7,667 von 10 aus 3 eigenen Noten zu 3 Filmen") }
        XCTAssertEqual(text.label.replacingOccurrences(of: "\n", with: " "), lines.joined(separator: " "))
        XCTAssertFalse(receipt.exists)
        editorButton("share", in: app, forward: false).tap()
        // The simulator receiver reports only after comparing every PNG byte.
        waitLabel("yearInReview.card.localReceipt", equals: "PNG lokal geprüft", in: app)
        revealInViewport(receipt, name: "PNG-Prüfung", scroll: editor, in: app, attempts: 40)
        XCTAssertTrue(ready.exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        editorButton("close", in: app).tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 8))
        XCTAssertFalse(receipt.exists)
        assertYear("2026", in: app)
    }

    func editorButton(_ id: String, in app: XCUIApplication, forward: Bool = true) -> XCUIElement {
        let button = app.buttons["yearInReview.card.\(id)"]
        revealInViewport(button, name: id, scroll: app.scrollViews["yearInReview.card.scroll"],
                         in: app, attempts: 40, initiallyForward: forward)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        XCTAssertTrue(button.isEnabled && button.isHittable)
        return button
    }
}
#endif
