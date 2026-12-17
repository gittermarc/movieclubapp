import XCTest

final class ClubHomeVisualTasksUITests: ClubHomeUITestCase {
    @MainActor
    func testTaskPreviewsStayCappedWhileCountsAndCompleteDestinationsRemainFull() {
        let app = launchClub(scenario: "many-tasks", arguments: ["-club-home-artwork", "success"])
        let ratingCount = app.staticTexts["shell.club.missing-ratings-count"]
        reveal(ratingCount, in: app)
        XCTAssertEqual(ratingCount.label, "7 fehlende Bewertungen")
        let ratings = app.scrollViews["shell.tab.club"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.rating."))
        XCTAssertEqual(ratings.count, 3)
        XCTAssertTrue(app.buttons["shell.club.rating.\(missingMovieID)"].label.contains("Jetzt bewerten"))
        XCTAssertGreaterThanOrEqual(app.buttons["shell.club.rating.\(missingMovieID)"].frame.height, 44)
        tapClub("missing-ratings", in: app)
        waitLabel("content.list.resultCount", equals: "7 von 11 Filmen", in: app)
        selectTab("Club", rawValue: "club", in: app)
        let pendingCount = app.staticTexts["shell.club.pending-count"]
        reveal(pendingCount, in: app)
        XCTAssertEqual(pendingCount.label, "6 offene Antworten")
        let pending = app.scrollViews["shell.tab.club"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.pending."))
        XCTAssertEqual(pending.count, 3)
        XCTAssertTrue(pending.element(boundBy: 0).label.contains("Vorschlag"))
        tapClub("all-responses", in: app)
        XCTAssertTrue(app.navigationBars["Offene Antworten"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.scrollViews["shell.club.responses-list"].buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.pending.")).count, 6)
        let last = app.buttons["shell.club.pending.77777777-7777-4777-8777-777777777707"]
        reveal(last, in: app)
        last.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCompletionCopyRequiresReadyUnambiguousDataAndDoesNotReplaceEmptyOrErrorStates() {
        let ready = launchClub(scenario: "ratings-current")
        let complete = ready.descendants(matching: .any).matching(identifier: "shell.club.ratings-complete").firstMatch
        reveal(complete, in: ready)
        XCTAssertTrue(complete.label.contains("Deine Bewertungen sind auf dem aktuellen Stand"))
        ready.terminate()
        for scenario in ["ratings-incomplete", "ratings-current-error", "empty-movies", "no-profile", "empty-members", "loading"] {
            let app = launchClub(scenario: scenario)
            XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "shell.club.ratings-complete").firstMatch.exists)
            if scenario == "ratings-incomplete" || scenario == "ratings-current-error" {
                reveal(app.staticTexts["shell.club.ratings-incomplete"], in: app)
            }
            app.terminate()
        }
    }

    @MainActor
    func testYearVisibilityAndLargeTextKeepTheCommonRatingEntry() {
        let standard = launchClub()
        let first = standard.buttons["shell.club.rating.\(missingMovieID)"]
        reveal(first, in: standard)
        XCTAssertTrue(first.label.contains("2030"))
        standard.terminate()
        let app = launchClub(scenario: "hide-years", arguments: ["-shell-ui-scroll-viewport", "-club-home-artwork", "success",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let action = app.buttons["shell.club.rating.\(missingMovieID)"]
        reveal(action, in: app)
        XCTAssertFalse(action.label.contains("2030"))
        XCTAssertTrue(action.label.contains("Lokaler Club-Testfilm mit einem sehr langen Titel für schmale Fenster und große Schrift"))
        action.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
