#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension CollectionExportUITestCase {
    func previewAndLocalCancellationAcrossThemes(directSave: Bool) {
        let app = launchExport(arguments: ["-shell-ui-export-theme", "-shell-ui-export-share", "retry"])
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        assertLocalReceipt("idle 0 0", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        changeExportTheme("redCarpet", in: app)
        assertSafeExport(in: app)
        XCTAssertFalse(header.exists)
        prepareFullExport(in: app)
        let bytes = assertFullPreview(in: app)
        capturePreview("redCarpet", in: app)
        changeExportTheme("driveIn", in: app)
        assertExportDestination(in: app)
        XCTAssertEqual(assertFullPreview(in: app), bytes)
        XCTAssertFalse(header.exists)
        capturePreview("driveIn", in: app)
        for id in ["save", "share"] {
            let action = app.buttons["export.\(id)"]
            reachExport(action, id: id, in: app)
            let frame = action.frame
            XCTAssertGreaterThanOrEqual(frame.height, 48 - max(frame.minY.ulp, frame.maxY.ulp))
        }

        // The local receiver cancels only after matching the complete synthetic file.
        submitLocalExport(in: app, includesBacklogRatings: true, directSave: directSave)
        waitLabel("export.share.status", equals: "Übergabe abgebrochen.", in: app)
        assertLocalReceipt("cancelled 1 1", in: app)
        changeExportTheme("redCarpet", in: app)
        XCTAssertEqual(assertFullPreview(in: app), bytes)
        waitLabel("export.share.status", equals: "Übergabe abgebrochen.", in: app)
        pressExport("edit", in: app)
        assertChoice("backlog.include", in: app)
        assertExtras(names: true, comments: true, locations: true, in: app)
        assertNoPreview(in: app)
        assertLocalReceipt("cancelled 1 1", in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    private func changeExportTheme(_ style: String, in app: XCUIApplication) {
        fixtureAction("export.theme", in: app)
        let action = app.buttons["shell.fixture.export.theme"]
        let applied = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", style), object: action)
        XCTAssertEqual(XCTWaiter.wait(for: [applied], timeout: 8), .completed)
    }

    private func capturePreview(_ style: String, in app: XCUIApplication) {
        let title = app.staticTexts["export.preview.filename"]
        reachExport(title, id: "preview.filename", in: app)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-THEMES-PR11-Export-\(style)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
