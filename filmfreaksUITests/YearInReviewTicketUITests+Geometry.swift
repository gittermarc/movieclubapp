#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import UIKit
import XCTest

@MainActor
extension YearInReviewTicketUITests {
    /// A second generation would require a second local read. Check the
    /// opening, reader count and unique accessibility subtree after each change.
    func checkPortraitResize(opening: UUID, in app: XCUIApplication) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        fixtureAction("year.narrow", in: app)
        waitLabel("shell.fixture.width", equals: "320", in: app)
        try checkPortraitIdentity(opening: opening, in: app)
        revealTicket(app.staticTexts["yearInReview.card.ready"], in: app)
        XCTAssertLessThanOrEqual(app.scrollViews["yearInReview.card.scroll"].frame.width, 321)
        captureGeometry("Story-Schmal", in: app)
        fixtureAction("year.wide", in: app)
        waitLabel("shell.fixture.width", equals: "window", in: app)
        try checkPortraitIdentity(opening: opening, in: app)

        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let expected = orientation.isLandscape ? "landscape" : "portrait"
            XCTAssertTrue(app.windows.firstMatch.wait(for: \.ticketAspect, toEqual: expected, timeout: 8))
            try checkPortraitIdentity(opening: opening, in: app)
        }
    }

    private func checkPortraitIdentity(opening: UUID, in app: XCUIApplication) throws {
        XCTAssertEqual(try openingID(in: app), opening)
        checkReadyGeometry(.story, in: app)
        waitLabel("yearInReview.card.motif", equals: "Motiv mit Filmcover", in: app)
        checkReads(1, in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.card.localReceipt"].exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
    }
}

private extension XCUIElement {
    @objc dynamic var ticketAspect: String {
        let size = frame.size
        guard size.width > 0, size.height > 0, size.width != size.height else { return "pending" }
        return size.width > size.height ? "landscape" : "portrait"
    }
}
#endif
