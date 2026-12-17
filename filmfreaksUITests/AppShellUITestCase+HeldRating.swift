import XCTest

extension AppShellUITestCase {
    /// A disabled save action alone cannot confirm the disk queue reached removal.
    @MainActor
    func heldCleanupButton(in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertFalse(app.buttons["shell.fixture.rating.draftFailure"].exists,
                       "Die angehaltene Bereinigung darf keinen Schreibfehler auslösen.", file: file, line: line)
        let button = app.buttons["shell.fixture.rating.releaseDraft"]
        let held = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "held"),
                                             object: button)
        XCTAssertEqual(XCTWaiter.wait(for: [held], timeout: 5), .completed,
                       "FIX11 Bereinigung noch nicht angehalten. " + heldRatingEvidence(in: app),
                       file: file, line: line)
        return button
    }

    @MainActor
    func continueTypingWhileHeld(in comment: XCUIElement, original: String, app: XCUIApplication,
                                 file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(comment.isHittable, file: file, line: line)
        XCTAssertEqual(comment.value as? String, original, file: file, line: line)
        // Saving leaves the keyboard and insertion point in this editor. A tap
        // near its lower right corner can land on the fixed test controls.
        if !app.keyboards.firstMatch.exists { comment.tap() }
        let suffix = " Neue Eingabe während des Speicherns."
        comment.typeText(suffix)
        XCTAssertEqual(comment.value as? String, original + suffix, file: file, line: line)
        XCTAssertEqual(app.buttons["shell.fixture.rating.releaseDraft"].value as? String,
                       "held", file: file, line: line)
    }

    @MainActor
    func releaseForPendingNavigation(_ button: XCUIElement, in app: XCUIApplication,
                                     file: StaticString = #filePath, line: UInt = #line) {
        let progress = app.descendants(matching: .any).matching(identifier: "shell.rating.navigationCheckpoint")
        XCTAssertTrue(progress.firstMatch.waitForExistence(timeout: 5), heldRatingEvidence(in: app),
                      file: file, line: line)
        XCTAssertEqual(button.value as? String, "held", file: file, line: line)
        XCTAssertTrue(button.isEnabled, file: file, line: line)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        button.tap()
    }

    @MainActor
    func assertRebasedCheckpoint(in app: XCUIApplication,
                                 file: StaticString = #filePath, line: UInt = #line) {
        // The reopened editor can also show the in-memory draft. Require
        // separate proof of a read-back containing the newly accepted basis.
        let button = app.buttons["shell.fixture.rating.releaseDraft"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertEqual(button.value as? String, "rebased", heldRatingEvidence(in: app), file: file, line: line)
        XCTAssertFalse(app.staticTexts["rating.editor.error"].exists, file: file, line: line)
    }

    /// A failed checkpoint must expose two separate decisions in the existing editor.
    @MainActor
    func assertHeldRatingControls(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(app.staticTexts.matching(identifier: "shell.rating.navigationHeld").count, 1,
                       file: file, line: line)
        XCTAssertEqual(app.buttons.matching(identifier: "shell.rating.retryNavigation").count, 1,
                       file: file, line: line)
        XCTAssertEqual(app.buttons.matching(identifier: "shell.rating.cancelNavigation").count, 1,
                       file: file, line: line)
        XCTAssertTrue(app.buttons["shell.rating.cancelNavigation"].isHittable, file: file, line: line)
    }

    /// Only counts and the fixture's phase/error code leave the editor.
    @MainActor
    func heldRatingEvidence(in app: XCUIApplication) -> String {
        let all = app.descendants(matching: .any)
        let progress = all.matching(identifier: "shell.rating.navigationCheckpoint").count
        let held = app.staticTexts.matching(identifier: "shell.rating.navigationHeld").count
        let inherited = app.buttons.matching(identifier: "shell.rating.navigationHeld").count
        let cancel = app.buttons.matching(identifier: "shell.rating.cancelNavigation").count
        let editor = app.buttons.matching(identifier: "rating.editor.close").count
        let errors = app.staticTexts.matching(identifier: "rating.editor.error").count
        let release = app.buttons["shell.fixture.rating.releaseDraft"].firstMatch
        let phase = release.exists ? (release.value as? String ?? "unknown") : "missing"
        return "FIX11 Editor=\(editor) Fehler=\(errors) Sicherung=\(progress) Hinweis=\(held) "
            + "TastenMitHinweisID=\(inherited) HierBleiben=\(cancel) Datei=\(phase)"
    }
}
