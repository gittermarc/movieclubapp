#if targetEnvironment(simulator)
import Foundation
import XCTest

@MainActor
extension YearInReviewAcceptanceUITests {
    func openFinalCard(chapters: Int, in app: XCUIApplication) {
        tapStory("next", in: app)
        progress(chapters, of: chapters, in: app)
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("card", in: app)
        checkGeometry(.card, in: app)
        assertNoTicket(in: app)
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        for id in ["month", "genre", "average", "title"] {
            let option = app.buttons["yearInReview.card." + id]
            XCTAssertTrue(option.waitForExistence(timeout: 8))
            XCTAssertTrue(option.isEnabled)
            XCTAssertEqual(option.isSelected, id == "month" || id == "genre")
        }
        XCTAssertFalse(coverRow(in: app).exists)
    }

    /// The local receiver only publishes a receipt after reading exactly one
    /// public.png from the real provider and matching the complete preview data.
    func verifyHandoff(personal: Bool, withCover: Bool, in app: XCUIApplication) {
        let format: YearInReviewGeometryUI = personal ? .story : .card
        checkGeometry(format, in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        let text = editor.staticTexts["yearInReview.card.text"]
        XCTAssertTrue(text.waitForExistence(timeout: 8))
        let expected = text.label
        XCTAssertFalse(expected.isEmpty)
        generate(cover: withCover, in: app)
        checkReadyGeometry(format, in: app)
        checkTicketText(personal: personal, title: withCover, in: app)
        XCTAssertEqual(text.label, expected)
        shareTicket(in: app)
        checkReadyGeometry(format, in: app)
        checkTicketText(personal: personal, title: withCover, in: app)
        XCTAssertEqual(text.label, expected)
        XCTAssertTrue(app.staticTexts["yearInReview.card.localReceipt"].exists)
    }

    func shareThenRemoveCover(in app: XCUIApplication) throws {
        // Story artwork can use the same pixel bucket as a cover. Compare the
        // read count against the snapshot after leaving the last scene.
        let probe = app.buttons["shell.fixture.year.revokeCover"]
        XCTAssertTrue(probe.waitForExistence(timeout: 8))
        let value = try XCTUnwrap(probe.value as? String)
        let before = try XCTUnwrap(Int(value))
        chooseGeometry(.story, from: .card, in: app)
        chooseTitle(in: app)
        checkPermission(granted: true, in: app)
        chooseCover(true, in: app)
        checkReads(before, in: app)
        verifyHandoff(personal: true, withCover: true, in: app)
        checkReads(before + 1, in: app)

        editTicket(in: app)
        checkGeometry(.story, in: app)
        checkCover(true, in: app)
        toggleHighlight("title", to: false, in: app)
        XCTAssertTrue(coverRow(in: app).waitForNonExistence(timeout: 8))
        assertNoTicket(in: app)
        verifyHandoff(personal: true, withCover: false, in: app)
        checkReads(before + 1, in: app)
        requests(in: app)
    }

    func closeCardAndShowNumbers(personal: Bool, in app: XCUIApplication) {
        pressTicket("close", in: app)
        XCTAssertTrue(app.scrollViews["yearInReview.card.scroll"].waitForNonExistence(timeout: 8))
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("allNumbers", in: app)
        assertNumbers(personal ? "personal.films" : "films", count: personal ? "4 Filme" : "5 Filme", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
    }
}
#endif
