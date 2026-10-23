import XCTest

final class MovieNightCompletionUITests: MovieNightCompletionUITestCase {
    @MainActor
    func testHomeAfterStartCompletesTheCurrentBacklogFilmAndOffersItsMissingRating() {
        let app = launchClub(scenario: "night-completion-before")
        app.buttons["shell.fixture.night.start"].tap()
        openCompletion(in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "movieNight.completion.selected-movie").firstMatch.label.contains("Lokaler Backlogfilm"))
        XCTAssertTrue(app.staticTexts["movieNight.completion.date-value"].exists)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.actual", equals: completionBacklogID, in: app)
        waitLabel("shell.fixture.completion.source", equals: "watched", in: app)
        XCTAssertTrue(app.buttons["movieNight.completion.rate"].exists)
        assertNoAutomaticWork(in: app)
        closeMovieNight(in: app)
        waitLabel("shell.club.night-heading", equals: "Nächster Filmabend", in: app)
        let missing = app.buttons["shell.club.rating.\(completionBacklogID)"]
        let count = app.staticTexts["shell.club.missing-ratings-count"]
        reveal(count, in: app)
        XCTAssertEqual(count.label, "4 fehlende Bewertungen")
        XCTAssertFalse(app.navigationBars["Meine Bewertung"].exists)
        reveal(missing, in: app)
        XCTAssertTrue(missing.exists)
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
    }

    @MainActor
    func testAnExplicitDifferentMovieKeepsTheSuggestionInBacklog() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        chooseMovie(alternativeID, in: app)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.actual", equals: alternativeID, in: app)
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "movieNight.completion.actual-movie").firstMatch.label.contains("Abweichender Backlogfilm"))
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testAlreadyWatchedFilmExplainsAndPreservesItsOriginalDate() {
        let app = launchClub(scenario: "night-completion")
        let before = app.staticTexts["shell.fixture.completion.original-date"].label
        openCompletion(in: app)
        chooseMovie(missingMovieID, in: app)
        let explanation = app.staticTexts["movieNight.completion.keeps-watched-data"]
        reveal(explanation, in: app)
        XCTAssertTrue(explanation.label.contains("bleiben erhalten"))
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.actual", equals: missingMovieID, in: app)
        waitLabel("shell.fixture.completion.original-date", equals: before, in: app)
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testExplicitNoMovieFinishesWithoutARatingAction() {
        let app = launchClub(scenario: "night-completion")
        openCompletion(in: app)
        let without = app.buttons["movieNight.completion.without"]
        reveal(without, in: app)
        without.tap()
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        XCTAssertTrue(app.staticTexts["movieNight.completion.no-movie"].exists)
        XCTAssertFalse(app.buttons["movieNight.completion.rate"].exists)
        waitLabel("shell.fixture.completion.actual", equals: "none", in: app)
        waitLabel("shell.fixture.completion.source", equals: "backlog", in: app)
        assertNoAutomaticWork(in: app)
    }

    @MainActor
    func testMissingReferenceRequiresAnExplicitNewChoice() {
        let app = launchClub(scenario: "night-completion-missing")
        openCompletion(in: app)
        XCTAssertFalse(app.buttons["movieNight.completion.confirm"].isEnabled)
        let issue = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "nicht mehr in dieser Gruppe verfügbar")).firstMatch
        reveal(issue, in: app)
        XCTAssertTrue(issue.exists)
        chooseMovie(missingMovieID, in: app)
        confirmCompletion(in: app)
        waitForCompletion(in: app)
        waitLabel("shell.fixture.completion.actual", equals: missingMovieID, in: app)
        assertNoAutomaticWork(in: app)
    }
}
