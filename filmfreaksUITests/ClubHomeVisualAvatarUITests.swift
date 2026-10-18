import XCTest

final class ClubHomeVisualAvatarUITests: ClubHomeUITestCase {
    @MainActor
    func testLocalAvatarSuccessInitialsAndFailuresKeepSharedActivityAccess() {
        for (scenario, expected) in [("success", "success"), ("missing", "empty"),
                                     ("corrupt", "failure"), ("failure", "failure")] {
            let app = launchClub(arguments: ["-club-home-avatars", scenario, "-club-home-artwork", "success"])
            reveal(app.buttons["shell.club.activity"], in: app)
            waitLabel("shell.fixture.avatar.state", equals: expected, in: app)
            let previews = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.activity-preview."))
            XCTAssertEqual(previews.count, 3)
            let labels = (0..<previews.count).map { previews.element(boundBy: $0).label }.joined(separator: " ")
            XCTAssertTrue(labels.contains("hat einen Film hinzugefügt"))
            XCTAssertTrue(labels.contains("hat einen Film bewertet"))
            XCTAssertTrue(labels.contains("Filmabend-Status"))
            app.buttons["shell.club.activity"].tap()
            XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 5))
            app.terminate()
        }
    }

    @MainActor
    func testDelayedOldGroupAvatarsCannotPublishOverTheCurrentGroup() {
        let app = launchClub(arguments: ["-club-home-avatars", "delayed"])
        reveal(app.buttons["shell.club.activity"], in: app)
        waitLabel("shell.fixture.avatar.state", equals: "loading", in: app)
        let reads = app.staticTexts["shell.fixture.avatar.reads"]
        let started = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", "0"), object: reads)
        XCTAssertEqual(XCTWaiter.wait(for: [started], timeout: 8), .completed)
        let before = app.staticTexts["shell.fixture.activationID"].label
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        reveal(app.buttons["shell.club.activity"], in: app)
        waitLabel("shell.fixture.avatar.state", equals: "success", in: app)
        let current = app.staticTexts["shell.fixture.activationID"].label
        XCTAssertNotEqual(current, before)
        XCTAssertTrue(app.staticTexts["shell.fixture.avatar.identity"].label.contains(current))
        app.buttons["shell.fixture.avatar.release"].tap()
        XCTAssertTrue(app.staticTexts["shell.fixture.avatar.url"].label.contains("group=shell-ui-group-b"))
        XCTAssertFalse(app.staticTexts["shell.fixture.avatar.identity"].label.contains(before))
    }

    @MainActor
    func testProfileSwitchAndAvatarVersionChangeUseTheNewPersonalImageIdentity() {
        let app = launchClub(arguments: ["-club-home-avatars", "delayed"])
        reveal(app.buttons["shell.club.activity"], in: app)
        waitLabel("shell.fixture.avatar.state", equals: "loading", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        app.buttons["shell.fixture.avatar.change"].tap()
        let url = app.staticTexts["shell.fixture.avatar.url"]
        let newer = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", "version=avatar-v2"), object: url)
        XCTAssertEqual(XCTWaiter.wait(for: [newer], timeout: 8), .completed)
        waitLabel("shell.fixture.avatar.state", equals: "success", in: app)
        app.buttons["shell.fixture.avatar.release"].tap()
        XCTAssertTrue(app.staticTexts["shell.fixture.avatar.identity"].label.contains("F9A2A089-FDBB-4324-8B25-C2A3747D078A"))
        XCTAssertTrue(url.label.contains("version=avatar-v2"))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
