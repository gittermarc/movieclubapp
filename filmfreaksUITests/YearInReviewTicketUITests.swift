#if targetEnvironment(simulator)
import XCTest

/// Real editor, PNG readback and local receiver. Only the permission and
/// the locally drawn poster come from the opt-in September test session.
final class YearInReviewTicketUITests: AppShellUITestCase, YearInReviewStoryUIFlow {
    @MainActor
    func testLocalPostersAloneDoNotPermitReusingTheClubWinner() {
        let app = openTicket(.denied)
        generate(cover: false, in: app)
        captureTicket("Kinosaal", in: app)
        checkTicketText(in: app)
        editTicket(in: app)
        chooseTitle(in: app)
        checkPermission(granted: false, in: app)
        generate(cover: false, in: app)
        checkTicketText(title: true, in: app)
        shareTicket(in: app)
    }

    @MainActor
    func testPersonalTicketSharesTheWinnerOnlyAfterSeparateConsent() {
        let app = openTicket(.allowed, personal: true)
        chooseTitle(in: app)
        checkPermission(granted: true, in: app)
        chooseCover(true, in: app)
        captureTicket("Freigabe", in: app)
        checkReads(0, in: app)
        generate(cover: true, in: app)
        captureTicket("Siegercover", in: app)
        checkTicketText(personal: true, title: true, in: app)
        shareTicket(in: app)
        checkReads(1, in: app)

        editTicket(in: app)
        checkCover(true, in: app)
        toggleHighlight("title", to: false, in: app)
        XCTAssertTrue(coverRow(in: app).waitForNonExistence(timeout: 8))
        chooseTitle(in: app)
        checkCover(false, in: app)
        generate(cover: false, in: app)
        checkTicketText(personal: true, title: true, in: app)
        checkReads(1, in: app)
    }

    @MainActor
    func testLargestTextCancelsTheHeldImageThenChecksANewPreviewAndLocalHandoff() {
        let app = openTicket(.held, personal: true)
        chooseTitle(in: app)
        chooseCover(true, in: app)
        checkReads(0, in: app)
        pressTicket("preview", in: app)
        let release = app.buttons["shell.fixture.year.releasePoster"]
        waitTicketValue(release, equals: "held")
        checkReads(1, in: app)
        assertNoTicket(in: app)
        pressTicket("cancel", in: app)
        XCTAssertTrue(app.buttons["yearInReview.card.preview"].waitForExistence(timeout: 8))
        fixtureAction("year.releasePoster", in: app)
        waitTicketValue(release, equals: "returned")
        checkReads(1, cancelled: true, in: app)
        assertNoTicket(in: app)
        checkCover(true, in: app)
        generate(cover: true, in: app)
        captureTicket("Grosse-Schrift", in: app)
        checkTicketText(personal: true, title: true, in: app)
        shareTicket(in: app)
        checkReads(2, cancelled: true, in: app)
        editTicket(in: app)
        chooseCover(false, in: app)
        generate(cover: false, in: app)
        checkTicketText(personal: true, title: true, in: app)
        shareTicket(in: app)
        checkReads(2, cancelled: true, in: app)
    }

    @MainActor
    func testWithdrawnPermissionRevokesTheVisibleTicketUntilExplicitCorrection() {
        let app = openTicket(.allowed)
        chooseTitle(in: app)
        chooseCover(true, in: app)
        generate(cover: true, in: app)
        checkTicketText(title: true, in: app)
        fixtureAction("year.revokeCover", in: app)
        correctCover(revoked: true, in: app)
        generate(cover: false, in: app)
        checkTicketText(title: true, in: app)
        shareTicket(in: app)
        checkReads(1, in: app)
    }

    @MainActor
    func testMissingLocalPosterAllowsACinemaTicketOnlyAfterCorrection() {
        let app = openTicket(.missing)
        chooseTitle(in: app)
        chooseCover(true, in: app)
        pressTicket("preview", in: app)
        correctCover(revoked: false, in: app)
        toggleHighlight("title", to: false, in: app)
        toggleHighlight("genre", to: false, in: app)
        toggleHighlight("month", to: false, in: app)
        generate(cover: false, in: app)
        captureTicket("Ohne-Highlights", in: app)
        checkTicketText(defaults: false, in: app)
        shareTicket(in: app)
        checkReads(2, in: app)
    }

    @MainActor
    func testPortraitWinnerKeepsOnePreviewAcrossResizingAndNeedsFreshApprovalAfterEditing() throws {
        let app = openTicket(.allowed, personal: true)
        let original = try openingID(in: app)
        chooseTitle(in: app)
        chooseCover(true, in: app)
        chooseGeometry(.story, from: .card, in: app)
        checkReads(0, in: app)
        generate(cover: true, in: app)
        checkReadyGeometry(.story, in: app)
        captureGeometry("Story-Siegercover", in: app)
        try checkPortraitResize(opening: original, in: app)
        revealTicketStub(in: app)
        captureGeometry("Abriss-Siegercover", in: app)
        checkTicketText(personal: true, title: true, in: app)
        shareTicket(in: app)
        checkReads(1, in: app)
        editTicket(in: app)
        chooseGeometry(.card, from: .story, in: app)
        checkCover(true, in: app)
        checkReads(1, in: app)
        generate(cover: true, in: app)
        checkReadyGeometry(.card, in: app)
        captureGeometry("Karte-Nach-Wechsel", in: app)
        checkTicketText(personal: true, title: true, in: app)
        shareTicket(in: app)
        checkReads(2, in: app)
        XCTAssertEqual(try openingID(in: app), original)
    }

    @MainActor
    func testSwitchingBackToTheCardRejectsTheHeldImageAtLargestText() {
        let app = openTicket(.held)
        chooseTitle(in: app)
        chooseCover(true, in: app)
        checkReads(0, in: app)
        pressTicket("preview", in: app)
        let release = app.buttons["shell.fixture.year.releasePoster"]
        waitTicketValue(release, equals: "held")
        checkReads(1, in: app)
        chooseGeometry(.story, from: .card, in: app)
        chooseGeometry(.card, from: .story, in: app)
        fixtureAction("year.releasePoster", in: app)
        waitTicketValue(release, equals: "returned")
        checkReads(1, cancelled: true, in: app)
        assertNoTicket(in: app)
        checkCover(true, in: app)
        generate(cover: true, in: app)
        checkReadyGeometry(.card, in: app)
        checkTicketText(title: true, in: app)
        shareTicket(in: app)
        checkReads(2, cancelled: true, in: app)
    }
}
#endif
