import XCTest

final class ClubHomeStateUITests: ClubHomeUITestCase {
    @MainActor
    func testMissingProfileAndEmptyMembershipExplainWhyPersonalTasksAreUnavailable() {
        let noProfile = launchClub(scenario: "no-profile")
        let profileCopy = noProfile.staticTexts[
            "Wähle dein Profil, um deine fehlenden Bewertungen und offenen Antworten zu sehen."]
        reveal(profileCopy, in: noProfile)
        XCTAssertFalse(noProfile.buttons["shell.club.rating.\(missingMovieID)"].exists)
        XCTAssertFalse(noProfile.buttons["shell.club.missing-ratings"].exists)
        noProfile.terminate()

        let empty = launchClub(scenario: "empty-members")
        let membersCopy = empty.staticTexts[
            "Legt zuerst die Mitglieder eures Clubs an. Danach erscheinen hier persönliche Aufgaben."]
        reveal(membersCopy, in: empty)
        XCTAssertFalse(empty.buttons["shell.club.missing-ratings"].exists)
    }

    @MainActor
    func testMissingNightShowsExistingPlanningAndUnratedClubHasNoInsight() {
        let noNight = launchClub(scenario: "no-night")
        tapClub("plan-night", in: noNight)
        XCTAssertTrue(noNight.navigationBars["Kalender"].waitForExistence(timeout: 5))
        noNight.terminate()
        let unrated = launchClub(scenario: "no-ratings")
        tapClub("missing-ratings", in: unrated)
        waitLabel("content.list.resultCount", equals: "7 von 7 Filmen", in: unrated)
        selectTab("Club", rawValue: "club", in: unrated)
        XCTAssertFalse(unrated.buttons["shell.club.insight"].exists)
    }

    @MainActor
    func testEmptyCollectionAndLoadErrorShowExplicitStates() {
        let empty = launchClub(scenario: "empty-movies")
        let emptyCopy = empty.staticTexts[
            "Sobald ihr einen gesehenen Film hinzufügt, kannst du ihn hier bewerten."]
        reveal(emptyCopy, in: empty)
        XCTAssertFalse(empty.buttons["shell.club.rating.\(missingMovieID)"].exists)
        empty.terminate()
        let failed = launchClub(scenario: "error")
        XCTAssertTrue(failed.descendants(matching: .any).matching(identifier: "shell.club.refresh-message")
            .firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(failed.buttons["shell.club.next-night"].exists)
    }

    @MainActor
    func testLoadingAndLargeTypeRetainReadableNativeActionsAndThreeActivityPreviews() {
        let loading = launchClub(scenario: "loading")
        XCTAssertTrue(loading.descendants(matching: .any).matching(identifier: "shell.club.loading")
            .firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(loading.buttons["shell.club.missing-ratings"].waitForNonExistence(timeout: 8))
        loading.terminate()
        let app = launchClub(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        tapClub("rating.\(missingMovieID)", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        app.buttons["rating.editor.close"].tap()
        let activity = app.buttons["shell.club.activity"]
        reveal(activity, in: app)
        let previews = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "shell.club.activity-preview."))
        XCTAssertEqual(previews.count, 3)
        activity.tap()
        XCTAssertTrue(app.navigationBars["Aktivität"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPullToRefreshUsesTheSingleCoordinatedAction() {
        let app = launchClub()
        let next = app.buttons["shell.club.next-night"]
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        let originalLabel = next.label
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        let scroll = app.scrollViews["shell.tab.club"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
            .press(forDuration: 0.1, thenDragTo:
                scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        waitLabel("shell.fixture.refreshCount", equals: "1", in: app)
        XCTAssertEqual(next.label, originalLabel)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }
}
