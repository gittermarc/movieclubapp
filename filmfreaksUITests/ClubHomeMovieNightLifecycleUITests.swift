import XCTest

final class ClubHomeMovieNightLifecycleUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testActualCardActionStillOpensTheNightAtAndAfterItsProposedStart() {
        let app = launchClub(scenario: "night-before")
        waitLabel("shell.club.night-heading", equals: "Heute", in: app)
        let action = app.buttons["shell.club.next-night"]
        reveal(action, in: app)
        XCTAssertFalse(action.label.contains("Beginn ist erreicht"))
        app.buttons["shell.fixture.night.start"].tap()
        waitForCopy("Beginn ist erreicht", in: action)
        XCTAssertTrue(action.label.contains("Durchführung ist nicht bestätigt"))
        XCTAssertTrue(action.label.contains("Geplant"))
        XCTAssertTrue(action.label.contains("Du hast zugesagt"))
        reveal(action, in: app)
        action.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        closeMovieNight(in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testOvernightCardNamesItsRealDateAndProposalStatus() {
        let app = launchClub(scenario: "night-proposed")
        app.buttons["shell.fixture.night.midnight"].tap()
        let heading = app.staticTexts["shell.club.night-heading"]
        waitForCopy("Filmabend vom", in: heading)
        XCTAssertTrue(heading.label.contains("18"))
        XCTAssertTrue(heading.label.contains("2030"))
        let action = app.buttons["shell.club.next-night"]
        reveal(action, in: app)
        XCTAssertTrue(action.label.contains("Vorschlag"))
        XCTAssertTrue(action.label.contains("Durchführung ist nicht bestätigt"))
        action.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCapturedCardActionIsRejectedAfterItsExclusiveFocusEnd() {
        let app = launchClub(scenario: "night-started")
        fixtureAction("club.capture-night", in: app)
        app.buttons["shell.fixture.night.end"].tap()
        waitLabel("shell.club.night-heading", equals: "Nächster Filmabend", in: app)
        let action = app.buttons["shell.club.next-night"]
        waitForCopy("Deine Antwort steht aus", in: action)
        XCTAssertFalse(action.label.contains("Beginn ist erreicht"))
        fixtureAction("club.execute", in: app)
        assertUnavailable(.movieNight, in: app)
        tapClub("calendar", in: app)
        XCTAssertTrue(app.navigationBars["Kalender"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testBegunNightSurvivesSizeAndTextChangesWithoutNewReadsOrNewSlots() throws {
        let app = launchAdaptiveClub(scenario: "night-started")
        let identities = try slotIdentities(in: app)
        let store = app.staticTexts["shell.fixture.storeIdentity"].label
        fixtureAction("club.read-baseline", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "baseline", in: app)
        for id in ["narrow", "text", "wide", "text"] {
            app.buttons["shell.fixture.club.layout.\(id)"].tap()
            XCTAssertEqual(try slotIdentities(in: app), identities)
            let action = app.buttons["shell.club.next-night"]
            reveal(action, in: app)
            XCTAssertTrue(action.label.contains("Beginn ist erreicht"))
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
            XCTAssertLessThanOrEqual(action.frame.width, app.windows.firstMatch.frame.width)
        }
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, store)
        fixtureAction("club.read-compare", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "unchanged", in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    @MainActor
    func testBegunNightActionCannotRegainRightsAfterAGroupRoundTrip() {
        let app = launchClub(scenario: "night-started")
        fixtureAction("club.capture-night", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.context, in: app)
        tapClub("next-night", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitForCopy(_ copy: String, in element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", copy), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 8), .completed)
    }
}
