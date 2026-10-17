import XCTest

final class RatingFlowContextUITests: RatingFlowUITestCase {
    @MainActor
    func testMemberSwitchCheckpointsBothDraftsAndRenameKeepsCurrentInput() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Entwurf für Mitglied eins.", in: app)
        selectMember(secondMemberID, in: app)
        assertComment("", in: app)
        enterComment("Entwurf für Mitglied zwei.", in: app)
        fixtureAction("rename", in: app)
        assertComment("Entwurf für Mitglied zwei.", in: app)
        selectMember(firstMemberID, in: app)
        assertComment("Entwurf für Mitglied eins.", in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
    }

    @MainActor
    func testGroupSwitchClosesOutdatedFlowAndRestoresOriginalGroupDraft() {
        let app = launchFixture()
        openDirect(in: app)
        enterComment("Entwurf gehört zur Standardgruppe.", in: app)
        fixtureAction("group", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 5))
        openDirect(in: app)
        assertComment("", in: app)
        enterComment("Entwurf gehört zur zweiten Gruppe.", in: app)
        fixtureAction("group", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 5))
        openDirect(in: app)
        assertComment("Entwurf gehört zur Standardgruppe.", in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
    }

    @MainActor
    func testLocalAdmissionFailureIsVisibleAndDraftSurvivesRelaunch() {
        let app = launchFixture(extraArguments: ["-rating-ui-local-failure"])
        openDirect(in: app)
        enterComment("Noch nicht lokal abgegeben.\n\nEntwurf bleibt erhalten.", in: app)
        save(in: app)
        let feedback = app.staticTexts["rating.flow.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertTrue(feedback.label.hasPrefix("Bewertung konnte nicht gespeichert werden"))
        assertComment("Noch nicht lokal abgegeben.\n\nEntwurf bleibt erhalten.", in: app)
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 0")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        openDirect(in: app)
        assertComment("Noch nicht lokal abgegeben.\n\nEntwurf bleibt erhalten.", in: app)
        XCTAssertTrue(app.staticTexts["rating.draft.status"].exists)
    }

    @MainActor
    func testPendingCloudSyncIsSuccessfulAndCleanupSurvivesRelaunch() {
        let app = launchFixture(extraArguments: ["-rating-ui-pending-sync"])
        openDirect(in: app)
        enterComment("Offline erfolgreich abgegeben.", in: app)
        save(in: app)
        let feedback = app.staticTexts["rating.flow.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertEqual(feedback.label, "Bewertung gespeichert – Synchronisierung ausstehend")
        closeFlow(in: app)
        XCTAssertEqual(app.staticTexts["rating.fixture.ratingCount"].label, "Abgegebene Bewertungen: 1")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["rating.fixture.ready"].waitForExistence(timeout: 8))
        openDirect(in: app)
        assertComment("Offline erfolgreich abgegeben.", in: app)
        XCTAssertFalse(app.staticTexts["rating.draft.status"].exists)
    }
}
