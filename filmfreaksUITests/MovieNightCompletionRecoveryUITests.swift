import XCTest

final class MovieNightCompletionRecoveryUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testGroupRoundTripWhileEditingDoesNotConfirmTheRetiredForm() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        fixtureAction("group", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.confirm"].exists)
        openCompletion(in: app)
        XCTAssertEqual(app.buttons["movieNight.completion.confirm"].label, "Abschluss bestätigen")
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testChangedInputsRequireConfirmationAndCancelDoesNotChangeData() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        app.buttons["movieNight.completion.without"].tap()
        app.buttons["movieNight.completion.cancel"].tap()
        XCTAssertTrue(app.buttons["Eingaben verwerfen"].waitForExistence(timeout: 5))
        app.buttons["Weiter bearbeiten"].tap()
        XCTAssertTrue(app.buttons["movieNight.completion.confirm"].exists)
        app.buttons["movieNight.completion.cancel"].tap()
        app.buttons["Eingaben verwerfen"].tap()
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testPartialMovieCommitRetriesTheSameOperationAndPreservesInputs() {
        let app = launchClub(scenario: "night-completion-retry")
        openCompletion(in: app)
        confirmCompletion(in: app)
        let confirm = app.buttons["movieNight.completion.confirm"]
        let retry = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@ AND enabled == true", "Abschluss fortsetzen"), object: confirm)
        XCTAssertEqual(XCTWaiter.wait(for: [retry], timeout: 8), .completed)
        let operation = app.staticTexts["shell.fixture.completion.operation"].label
        XCTAssertNotEqual(operation, "none")
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        waitLabel("shell.fixture.completion.source", equals: "watched", in: app)
        let location = app.descendants(matching: .any).matching(identifier: "movieNight.completion.location").firstMatch
        XCTAssertTrue(location.exists)
        XCTAssertFalse(location.isEnabled)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.saved", equals: operation, in: app)
        waitLabel("shell.fixture.completion.operation", equals: operation, in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testProfileRoundTripWhileEditingCannotConfirmTheOldInputs() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        fixtureAction("profile", in: app)
        fixtureAction("profile", in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.confirm"].isEnabled)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testProfileChangeDuringCommitCannotPublishSuccessOrAcceptMoreInput() {
        let app = launchClub(scenario: "night-completion-held")
        openCompletion(in: app)
        confirmCompletion(in: app)
        waitLabel("shell.fixture.completion.step", equals: "intent", in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.confirm"].isEnabled)
        XCTAssertFalse(app.buttons["movieNight.completion.cancel"].isEnabled)
        fixtureAction("profile", in: app)
        fixtureAction("profile", in: app)
        app.buttons["shell.fixture.completion.release"].tap()
        XCTAssertFalse(app.buttons["movieNight.completion.confirm"].isEnabled)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.rate"].exists)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testGroupChangeDuringCommitKeepsTheAcceptedOperationInItsOriginalGroup() {
        let app = launchClub(scenario: "night-completion-held")
        openCompletion(in: app)
        confirmCompletion(in: app)
        waitLabel("shell.fixture.completion.step", equals: "intent", in: app)
        let operation = app.staticTexts["shell.fixture.completion.operation"].label
        fixtureAction("group", in: app)
        app.buttons["shell.fixture.completion.release"].tap()
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
        fixtureAction("group", in: app)
        openCompletion(in: app)
        XCTAssertEqual(app.buttons["movieNight.completion.confirm"].label, "Abschluss fortsetzen")
        XCTAssertEqual(app.staticTexts["shell.fixture.completion.operation"].label, operation)
        waitLabel("shell.fixture.completion.saved", equals: "none", in: app)
    }
}
