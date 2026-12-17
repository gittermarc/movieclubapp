import XCTest

final class ClubHomeAdaptiveAppearanceUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testLightPlainAndDarkCardsKeepCompleteTasksAndRealDestinationsAtAccessibilityType() {
        for style in ["compact-plain", "cozy-dark"] {
            let app = launchAdaptiveClub(arguments: ["-shell-ui-scroll-viewport", "-club-home-display", style, "-club-home-large-text",
                "-club-home-reduce-motion", "-club-home-reduce-transparency", "-club-home-increase-contrast",
                "-club-home-artwork", "corrupt", "-club-home-avatars", "corrupt"])
            waitForColumns(false, in: app)
            waitForColumns(false, section: "year", in: app)
            let next = app.buttons["shell.club.next-night"]
            reveal(next, in: app)
            XCTAssertTrue(next.label.contains("Ein langer Filmvorschlag aus dem Backlog"))
            XCTAssertTrue(next.label.contains("Geplant"))
            XCTAssertTrue(next.label.contains("Du hast zugesagt"))
            XCTAssertTrue(next.label.contains("2030"))
            waitLabel("shell.fixture.artwork.state", equals: "failure", in: app)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "Club-\(style)-Accessibility-Kontrast-Posterfehler"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            tapClub("all-responses", in: app)
            XCTAssertTrue(app.navigationBars["Offene Antworten"].waitForExistence(timeout: 8))
            returnToClubHome(in: app)
            tapClub("yearly-goal", in: app)
            XCTAssertTrue(app.navigationBars["Ziele"].waitForExistence(timeout: 8))
            waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
            app.terminate()
        }
    }

    @MainActor
    func testNoOpenTasksIsDistinctFromUnavailableAndDoesNotWriteByScrolling() {
        let app = launchAdaptiveClub(scenario: "no-open-tasks", arguments: ["-club-home-display", "cozy-dark"])
        let complete = app.staticTexts["shell.club.ratings-complete"]
        reveal(complete, in: app)
        XCTAssertTrue(complete.label.contains("auf dem aktuellen Stand"))
        reveal(app.staticTexts["Zurzeit sind keine Antworten auf kommende Filmabende offen."], in: app)
        XCTAssertFalse(app.buttons["shell.club.all-responses"].exists)
        fixtureAction("club.read-baseline", in: app)
        reveal(app.buttons["shell.club.yearly-goal"], in: app)
        app.buttons["shell.fixture.club.layout.narrow"].tap()
        waitForColumns(false, in: app)
        fixtureAction("club.read-compare", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "unchanged", in: app)
        app.terminate()
        let unavailable = launchAdaptiveClub(scenario: "unavailable")
        XCTAssertTrue(unavailable.descendants(matching: .any).matching(identifier: "shell.club.refresh-message")
            .firstMatch.waitForExistence(timeout: 8))
        reveal(unavailable.staticTexts["shell.club.ratings-unavailable"], in: unavailable)
        XCTAssertFalse(unavailable.staticTexts["shell.club.ratings-complete"].exists)
        XCTAssertFalse(unavailable.buttons["shell.club.insight"].exists)
        reveal(unavailable.staticTexts["shell.club.goal-unavailable"], in: unavailable)
    }

    @MainActor
    func testSameContextRefreshIsCompactAndKeepsExistingActionsAndSlots() throws {
        let app = launchAdaptiveClub(scenario: "refreshing", arguments: ["-club-home-reduce-motion"])
        let ids = try slotIdentities(in: app)
        let action = app.buttons["shell.club.next-night"]
        XCTAssertTrue(action.waitForExistence(timeout: 8))
        XCTAssertTrue(action.isEnabled)
        let label = action.label
        let notice = app.descendants(matching: .any).matching(identifier: "shell.club.loading").firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 8))
        XCTAssertLessThan(notice.frame.height, 60)
        app.buttons["shell.fixture.club.layout.refresh"].tap()
        XCTAssertTrue(notice.waitForNonExistence(timeout: 8))
        XCTAssertEqual(try slotIdentities(in: app), ids)
        XCTAssertEqual(action.label, label)
        app.buttons["shell.fixture.club.layout.refresh"].tap()
        XCTAssertTrue(notice.waitForExistence(timeout: 8))
        XCTAssertEqual(try slotIdentities(in: app), ids)
        tapClub("next-night", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 8))
    }
}
