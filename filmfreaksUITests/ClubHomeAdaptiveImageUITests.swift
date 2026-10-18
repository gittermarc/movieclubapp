import XCTest

final class ClubHomeAdaptiveImageUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testDelayedImagesAcrossWidthTextAndContextRoundTripsOnlyPublishForTheFinalContext() throws {
        let app = launchAdaptiveClub(arguments: ["-club-home-artwork", "delayed", "-club-home-avatars", "delayed"])
        reveal(app.buttons["shell.club.activity"], in: app)
        waitLabel("shell.fixture.artwork.state", equals: "loading", in: app)
        waitLabel("shell.fixture.avatar.state", equals: "loading", in: app)
        let slots = try slotIdentities(in: app)
        let originalActivation = app.staticTexts["shell.fixture.activationID"].label
        let target = app.staticTexts["shell.fixture.artwork.target"].label
        let avatarTarget = app.staticTexts["shell.fixture.avatar.target"].label
        for width in ["narrow", "wide"] {
            app.buttons["shell.fixture.club.layout.\(width)"].tap()
            XCTAssertEqual(try slotIdentities(in: app), slots)
        }
        app.buttons["shell.fixture.club.layout.text"].tap()
        waitForColumns(false, in: app)
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", target),
            object: app.staticTexts["shell.fixture.artwork.target"])
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 8), .completed)
        app.buttons["shell.fixture.club.layout.text"].tap()
        waitLabel("shell.fixture.artwork.target", equals: target, in: app)
        waitLabel("shell.fixture.avatar.target", equals: avatarTarget, in: app)
        let geometry = try sample("night", in: app)

        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        let activation = app.staticTexts["shell.fixture.activationID"].label
        XCTAssertNotEqual(activation, originalActivation)
        let originalPersonal = try waitForAvatarPrefix(activation: activation,
            profile: "322334E4-7671-4443-B50B-D159BEE8EC05", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Zwei", in: app)
        _ = try waitForAvatarPrefix(activation: activation, profile: "F9A2A089-FDBB-4324-8B25-C2A3747D078A", in: app)
        fixtureAction("profile", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        let finalPersonal = try waitForAvatarPrefix(activation: activation,
            profile: "322334E4-7671-4443-B50B-D159BEE8EC05", in: app)
        XCTAssertNotEqual(originalPersonal, finalPersonal)
        app.buttons["shell.fixture.artwork.release"].tap()
        app.buttons["shell.fixture.avatar.release"].tap()
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        waitLabel("shell.fixture.avatar.state", equals: "success", in: app)
        XCTAssertTrue(app.staticTexts["shell.fixture.artwork.identity"].label.contains(activation))
        XCTAssertFalse(app.staticTexts["shell.fixture.artwork.identity"].label.contains(originalActivation))
        XCTAssertTrue(app.staticTexts["shell.fixture.artwork.url"].label.hasSuffix("/club-artwork-a.png"))
        XCTAssertTrue(app.staticTexts["shell.fixture.avatar.identity"].label.hasPrefix(finalPersonal + "|"))
        XCTAssertEqual(app.staticTexts["shell.fixture.artwork.target"].label, target)
        let completed = try sample("night", in: app)
        XCTAssertEqual(completed.width, geometry.width, accuracy: 1)
        XCTAssertEqual(completed.height, geometry.height, accuracy: 1)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }

    @MainActor
    private func waitForAvatarPrefix(activation: String, profile: String, in app: XCUIApplication) throws -> String {
        let element = app.staticTexts["shell.fixture.avatar.identity"]
        let pattern = "shell-ui-group-a\\|\(activation)\\|[^|]+\\|\(profile)\\|activity-avatar\\|.*"
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES %@", pattern), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 8), .completed)
        let parts = element.label.split(separator: "|")
        XCTAssertGreaterThanOrEqual(parts.count, 6)
        return parts.prefix(4).joined(separator: "|")
    }
}
