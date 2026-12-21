#if targetEnvironment(simulator)
import UIKit
import XCTest

final class CollectionExportPhoneUITests: CollectionExportUITestCase {
    @MainActor
    func testSearchAndSafeJSON() throws { try runPhone(searchAndSafeJSON) }

    @MainActor
    func testCompleteClubCSVAndBacklogConsent() throws { try runPhone(completeClubCSVAndBacklogConsent) }

    @MainActor
    func testPersonalSelectionAndSecondDialect() throws { try runPhone(personalSelectionAndSecondDialect) }

    @MainActor
    func testCancellationAndFreshOpening() throws { try runPhone(cancellationAndFreshOpening) }

    @MainActor
    func testNoProfileAndEmptySelection() throws { try runPhone(noProfileAndEmptySelection) }

    @MainActor
    func testMaximumTextAndWindowChanges() throws { try runPhone { maximumTextAndWindowChanges(pad: false) } }

    @MainActor
    private func runPhone(_ scenario: @MainActor () -> Void) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Nur für iPhone.")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        scenario()
    }
}
#endif
