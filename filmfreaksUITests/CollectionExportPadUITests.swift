#if targetEnvironment(simulator)
import Foundation
import UIKit
import XCTest

final class CollectionExportPadUITests: CollectionExportUITestCase {
    @MainActor
    func testPreviewAndLocalCancellationAcrossThemes() throws {
        try runPad { previewAndLocalCancellationAcrossThemes(directSave: false) }
    }

    @MainActor
    func testSearchAndSafeJSON() throws { try runPad(searchAndSafeJSON) }

    @MainActor
    func testCompleteClubCSVAndBacklogConsent() throws { try runPad(completeClubCSVAndBacklogConsent) }

    @MainActor
    func testPersonalSelectionAndSecondDialect() throws { try runPad(personalSelectionAndSecondDialect) }

    @MainActor
    func testCancellationAndFreshOpening() throws { try runPad(cancellationAndFreshOpening) }

    @MainActor
    func testNoProfileAndEmptySelection() throws { try runPad(noProfileAndEmptySelection) }

    @MainActor
    func testMaximumTextAndWindowChanges() throws { try runPad { maximumTextAndWindowChanges(pad: true) } }

    @MainActor
    func testShareFullJSONAtMaximumText() throws { try runPad(shareFullJSONAtMaximumText) }

    @MainActor
    func testShareFullSemicolonCSV() throws { try runPad(shareFullSemicolonCSV) }

    @MainActor
    func testShareFullCommaCSV() throws { try runPad(shareFullCommaCSV) }

    @MainActor
    func testShareMinimalAndReturn() throws { try runPad(shareMinimalAndReturn) }

    @MainActor
    func testSharePersonalSelection() throws { try runPad(sharePersonalSelection) }

    @MainActor
    func testShareCancelAndFailureRequireExplicitRetry() throws { try runPad(shareCancelAndFailureRequireExplicitRetry) }

    @MainActor
    func testSearchAndRestrictClubCSVAfterCancellation() throws { try runPad(searchAndRestrictClubCSVAfterCancellation) }

    @MainActor
    func testSwitchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup() throws {
        try runPad(switchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup)
    }

    @MainActor
    private func runPad(_ scenario: @MainActor () -> Void) throws {
        // The unfiltered plan also discovers this class on phones.
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Nur für iPad.")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        scenario()
    }

    @MainActor
    override func verifyWindow(in app: XCUIApplication) {
        XCTAssertGreaterThanOrEqual(app.windows.firstMatch.frame.width, 900)
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height)
    }

    /// Only match a real tab or sidebar row, including when returning from another tab.
    @MainActor
    override func selectTab(_ title: String, rawValue: String, in app: XCUIApplication) {
        let tab = app.tabBars.buttons[title]
        let target: XCUIElement
        if tab.exists && tab.isHittable {
            target = tab
        } else {
            let rows = app.cells.containing(.staticText, identifier: title)
            if !rows.firstMatch.exists || !rows.firstMatch.isHittable {
                let toggle = app.buttons.matching(NSPredicate(
                    format: "identifier ==[c] %@ OR label CONTAINS[c] %@ OR label CONTAINS[c] %@",
                    "ToggleSideBar", "Seitenleiste", "Sidebar"
                )).firstMatch
                XCTAssertTrue(toggle.waitForExistence(timeout: 5))
                XCTAssertTrue(toggle.isHittable)
                toggle.tap()
            }
            target = rows.firstMatch
        }
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        XCTAssertTrue(target.wait(for: \.isHittable, toEqual: true, timeout: 5))
        target.tap()
        waitLabel("shell.fixture.selectedTab", equals: rawValue, in: app)
    }
}
#endif
