#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func waitTicketValue(_ element: XCUIElement, equals expected: String) {
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        let value = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected),
                                              object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [value], timeout: 8), .completed, expected)
    }

    func checkReads(_ count: Int, cancelled: Bool = false, in app: XCUIApplication) {
        let expected = String(count) + (cancelled ? " cancelled" : "")
        waitTicketValue(app.buttons["shell.fixture.year.revokeCover"], equals: expected)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    func assertNoTicket(in app: XCUIApplication) {
        XCTAssertFalse(app.staticTexts["yearInReview.card.ready"].exists)
        XCTAssertFalse(app.buttons["yearInReview.card.share"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.card.localReceipt"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }

    func generate(cover: Bool, in app: XCUIApplication) {
        assertNoTicket(in: app)
        pressTicket("preview", in: app)
        let ready = app.staticTexts["yearInReview.card.ready"]
        XCTAssertTrue(ready.waitForExistence(timeout: 8))
        revealTicket(ready, in: app)
        let label = cover ? "Motiv mit Filmcover" : "Motiv mit Kinosaal"
        waitLabel("yearInReview.card.motif", equals: label, in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.card.error"].exists)
        XCTAssertFalse(app.staticTexts["yearInReview.card.localReceipt"].exists)
        XCTAssertFalse(coverRow(in: app).exists)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }

    func checkTicketText(personal: Bool = false, defaults: Bool = true, title: Bool = false,
                         in app: XCUIApplication) {
        let heading = personal ? "Mein Jahr 2026" : "Unser Jahr 2026"
        let count = personal ? "Filme mit meinem Beitrag · 4" : "Filme im Club · 5"
        var lines = ["The Movie Club", heading, "Stand 30. September 2026", count]
        if defaults { lines += ["Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"] }
        if title { lines.append("Spitzenfilm · Flut") }
        let editor = app.scrollViews["yearInReview.card.scroll"]
        let group = editor.descendants(matching: .any).matching(identifier: "yearInReview.card.previewContent")
        XCTAssertEqual(group.count, 1)
        let text = group.firstMatch.staticTexts["yearInReview.card.text"]
        revealTicket(text, in: app)
        XCTAssertEqual(text.label.replacingOccurrences(of: "\n", with: " "), lines.joined(separator: " "))
        XCTAssertEqual(editor.staticTexts.matching(identifier: "yearInReview.card.text").count, 1)
        XCTAssertEqual(editor.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", text.label)).count, 1)
        XCTAssertFalse(group.firstMatch.images.firstMatch.exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }

    func shareTicket(in app: XCUIApplication) {
        XCTAssertFalse(app.staticTexts["yearInReview.card.localReceipt"].exists)
        pressTicket("share", in: app)
        waitLabel("yearInReview.card.localReceipt", equals: "PNG lokal geprüft", in: app)
        XCTAssertTrue(app.staticTexts["yearInReview.card.ready"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
    }

    func editTicket(in app: XCUIApplication) {
        pressTicket("edit", in: app)
        XCTAssertTrue(app.staticTexts["yearInReview.card.ready"].waitForNonExistence(timeout: 8))
        assertNoTicket(in: app)
        XCTAssertTrue(app.buttons["yearInReview.card.preview"].waitForExistence(timeout: 8))
    }
}

@MainActor
extension YearInReviewTicketUITests {
    func correctCover(revoked: Bool, in app: XCUIApplication) {
        let error = app.staticTexts["yearInReview.card.error"]
        XCTAssertTrue(error.waitForExistence(timeout: 8))
        revealTicket(error, in: app)
        XCTAssertTrue(error.label.contains("Filmcover") && error.label.contains("Kinosaal"))
        assertNoTicket(in: app)
        XCTAssertTrue(app.buttons["yearInReview.card.title"].isSelected)
        checkReads(1, in: app)
        if revoked {
            checkCover(true, in: app)
            XCTAssertFalse(app.buttons["yearInReview.card.preview"].exists)
            XCTAssertEqual(app.buttons["yearInReview.card.cinema"].label, "Kinosaal wählen")
            pressTicket("cinema", in: app)
            checkCover(false, enabled: false, in: app)
        } else {
            XCTAssertEqual(app.buttons["yearInReview.card.preview"].label, "Erneut versuchen")
            pressTicket("preview", in: app)
            checkReads(2, in: app)
            XCTAssertTrue(error.waitForExistence(timeout: 8))
            assertNoTicket(in: app)
            chooseCover(false, in: app)
        }
        XCTAssertTrue(error.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.buttons["yearInReview.card.title"].isSelected)
        assertNoTicket(in: app)
    }

    func captureTicket(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["shell.fixture.error"].exists)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR07-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
