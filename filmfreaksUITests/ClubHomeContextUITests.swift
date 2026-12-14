import XCTest

final class ClubHomeContextUITests: ClubHomeUITestCase {
    @MainActor
    func testRemovedMovieAndMovieNightAreExplainedWhenCapturedVisibleActionsExecute() {
        let app = launchClub()
        XCTAssertTrue(app.buttons["shell.club.next-night"].waitForExistence(timeout: 8))
        fixtureAction("club.capture-rating", in: app)
        fixtureAction("club.remove-movie", in: app)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.movie, in: app)
        fixtureAction("club.capture-night", in: app)
        fixtureAction("club.remove-night", in: app)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.movieNight, in: app)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
    }

    @MainActor
    func testCapturedPersonalActionCannotCrossProfileOrGroupActivationChanges() {
        let app = launchClub()
        XCTAssertTrue(app.buttons["shell.club.next-night"].waitForExistence(timeout: 8))
        fixtureAction("club.capture-rating", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.context, in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.context, in: app)

        XCTAssertTrue(app.buttons["shell.club.next-night"].waitForExistence(timeout: 8))
        fixtureAction("club.capture-night", in: app)
        let activation = app.staticTexts["shell.fixture.activationID"].label
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        XCTAssertNotEqual(app.staticTexts["shell.fixture.activationID"].label, activation)
        fixtureAction("club.execute", in: app)
        assertUnavailable(.context, in: app)
        tapClub("next-night", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }
}
