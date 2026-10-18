import XCTest

final class ClubHomePosterHeroUITests: ClubHomeUITestCase {
    @MainActor
    func testLocalPosterSuccessMissingAndFailuresKeepTheExistingNightAction() {
        for (scenario, state) in [("success", "success"), ("missing", "empty"),
                                  ("corrupt", "failure"), ("failure", "failure")] {
            let app = launchClub(arguments: ["-club-home-artwork", scenario])
            waitLabel("shell.fixture.artwork.state", equals: state, in: app)
            let action = app.buttons["shell.club.next-night"]
            reveal(action, in: app)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
            XCTAssertTrue(action.label.contains("Geplant"))
            XCTAssertTrue(action.label.contains("Du hast zugesagt"))
            XCTAssertTrue(action.label.contains("Ein langer Filmvorschlag"))
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "Club-Poster-\(scenario)"
            picture.lifetime = .keepAlways
            add(picture)
            action.tap()
            XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
            app.terminate()
        }
    }

    @MainActor
    func testOwnResponseCopyRemainsIndependentOfTheScheduledStatus() {
        for (scenario, copy) in [("pending", "Deine Antwort steht aus"),
                                 ("declined", "Du hast abgesagt"),
                                 ("no-profile", "Wähle dein Profil")] {
            let app = launchClub(scenario: scenario)
            let action = app.buttons["shell.club.next-night"]
            XCTAssertTrue(action.waitForExistence(timeout: 8))
            XCTAssertTrue(action.label.contains("Geplant"))
            XCTAssertTrue(action.label.contains(copy))
            app.terminate()
        }
    }

    @MainActor
    func testDelayedOldGroupPosterCannotReplaceTheCurrentGroupPoster() {
        let app = launchClub(arguments: ["-club-home-artwork", "delayed"])
        waitLabel("shell.fixture.artwork.state", equals: "loading", in: app)
        let before = app.staticTexts["shell.fixture.activationID"].label
        fixtureAction("group", in: app)
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", before),
                                               object: app.staticTexts["shell.fixture.activationID"])
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 8), .completed)
        let current = app.staticTexts["shell.fixture.activationID"].label
        app.buttons["shell.fixture.artwork.release"].tap()
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        XCTAssertTrue(app.staticTexts["shell.fixture.artwork.identity"].label.contains(current))
        XCTAssertTrue(app.staticTexts["shell.fixture.artwork.url"].label.hasSuffix("/club-artwork-b.png"))
        XCTAssertFalse(app.staticTexts["shell.fixture.artwork.identity"].label.contains(before))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testLargeTypeProposedNightAndMissingFilmKeepTheirRealDestinations() {
        let arguments = ["-club-home-artwork", "success", "-UIPreferredContentSizeCategoryName",
                         "UICTContentSizeCategoryAccessibilityXXXL"]
        let proposed = launchClub(scenario: "proposed", arguments: arguments)
        let action = proposed.buttons["shell.club.next-night"]
        reveal(action, in: proposed)
        XCTAssertTrue(action.label.contains("Vorschlag"))
        action.tap()
        XCTAssertTrue(proposed.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        proposed.terminate()
        let noFilm = launchClub(scenario: "no-film", arguments: arguments)
        reveal(noFilm.buttons["shell.club.next-night"], in: noFilm)
        XCTAssertTrue(noFilm.buttons["shell.club.next-night"].label.contains("Der Film ist noch offen"))
        tapClub("calendar", in: noFilm)
        XCTAssertTrue(noFilm.navigationBars["Kalender"].waitForExistence(timeout: 5))
    }
}
