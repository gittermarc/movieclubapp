#if targetEnvironment(simulator)
import UIKit
import XCTest

final class CollectionExportPhoneUITests: CollectionExportUITestCase {
    @MainActor
    func testPreviewAndLocalCancellationAcrossThemes() throws {
        try runPhone { previewAndLocalCancellationAcrossThemes(directSave: true) }
    }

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
    func testShareFullJSONAtMaximumText() throws { try runPhone(shareFullJSONAtMaximumText) }

    @MainActor
    func testShareFullSemicolonCSV() throws { try runPhone(shareFullSemicolonCSV) }

    @MainActor
    func testShareFullCommaCSV() throws { try runPhone(shareFullCommaCSV) }

    @MainActor
    func testShareMinimalAndReturn() throws { try runPhone(shareMinimalAndReturn) }

    @MainActor
    func testSharePersonalSelection() throws { try runPhone(sharePersonalSelection) }

    @MainActor
    func testShareCancelAndFailureRequireExplicitRetry() throws { try runPhone(shareCancelAndFailureRequireExplicitRetry) }

    @MainActor
    func testSearchAndRestrictClubCSVAfterCancellation() throws { try runPhone(searchAndRestrictClubCSVAfterCancellation) }

    @MainActor
    func testSwitchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup() throws {
        try runPhone(switchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup)
    }

    @MainActor
    private func runPhone(_ scenario: @MainActor () -> Void) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Nur für iPhone.")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        scenario()
    }
}
#endif
