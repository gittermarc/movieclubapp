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
        // Both answers determine automatic scheduling. The personal message
        // follows the selected member even when only the other answer changes.
        let cases = [
            ("pending", "Deine Antwort steht aus", false, "1 dabei · 0 abgesagt · 1 offen"),
            ("declined", "Du hast abgesagt", false, "1 dabei · 1 abgesagt · 0 offen"),
            ("no-profile", "Wähle dein Profil", true, "2 dabei · 0 abgesagt · 0 offen"),
            ("full", "Du hast zugesagt", true, "2 dabei · 0 abgesagt · 0 offen"),
            ("proposed", "Du hast zugesagt", false, "1 dabei · 0 abgesagt · 1 offen")
        ]
        for (scenario, copy, scheduled, counts) in cases {
            let app = launchClub(scenario: scenario)
            let action = app.buttons["shell.club.next-night"]
            XCTAssertTrue(action.waitForExistence(timeout: 8))
            if scheduled {
                XCTAssertTrue(action.label.contains("Geplant"))
                XCTAssertFalse(action.label.contains("Vorschlag"))
            } else {
                XCTAssertTrue(action.label.contains("Vorschlag"))
                XCTAssertFalse(action.label.contains("Geplant"))
            }
            XCTAssertTrue(action.label.contains(counts), "\(scenario) · \(action.label)")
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
        let arguments = ["-shell-ui-scroll-viewport", "-club-home-artwork", "success", "-UIPreferredContentSizeCategoryName",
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
