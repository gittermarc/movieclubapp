#if targetEnvironment(simulator)
import Foundation
import UIKit
import XCTest

/// Real shell destinations with the offline September history and no poster provider.
final class YearInReviewStoryUITests: AppShellUITestCase, YearInReviewUIFlow {
    @MainActor
    func testStatisticsSwipeChaptersEditorAndRestartKeepOneOpening() throws {
        let app = launchStatistics(holdPeople: true)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        openReview(in: app)
        let opening = try openingID(in: app)
        let start = reportAction("start", in: app)
        capture("Club-Einstieg", in: app)
        start.tap()
        let first = scene("opening", contains: "5 Filme im Club", in: app)
        waitLabel("yearInReview.story.progress", equals: "Kapitel 1 von 3", in: app)
        capture("Club-Vorspann", in: app)
        swipe(first, forward: true, in: app)
        let highlight = scene("highlight", contains: "10 Beiträge", in: app)
        waitLabel("yearInReview.story.progress", equals: "Kapitel 2 von 3", in: app)
        capture("Club-Hoehepunkt", in: app)
        swipe(highlight, forward: false, in: app)
        scene("opening", contains: "5 Filme im Club", in: app)
        tapStory("next", in: app)
        scene("highlight", contains: "10 Beiträge", in: app)
        tapStory("previous", in: app)
        scene("opening", contains: "5 Filme im Club", in: app)

        // On regular-width tablets the chapter list is already beside the stage.
        if app.buttons["yearInReview.story.chapters"].exists { tapStory("chapters", in: app) }
        let finalChapter = storyButton("chapter.finale", in: app)
        capture("Club-Kapitel", in: app)
        finalChapter.tap()
        scene("finale", contains: "Jahreskarte", in: app)
        waitLabel("yearInReview.story.progress", equals: "Kapitel 3 von 3", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        capture("Club-Karte", in: app)
        tapStory("card", in: app)
        let editor = app.scrollViews["yearInReview.card.scroll"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        XCTAssertEqual(try openingID(in: app), opening)
        let back = app.buttons["yearInReview.card.close"]
        revealInViewport(back, name: "Karte schließen", scroll: editor, in: app, attempts: 24).tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 8))
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("restart", in: app)
        scene("opening", contains: "5 Filme im Club", in: app)
        tapStory("close", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitLabel("shell.fixture.stats.loads", equals: "1", in: app)
        app.buttons["shell.fixture.stats.release"].tap()
    }

    @MainActor
    func testClubToPersonalSurvivesTabsWidthRotationAndBackgroundUntilProfileLoss() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = enterFromClub()
        let opening = try openingID(in: app)
        reportAction("start", in: app).tap()
        scene("opening", contains: "5 Filme im Club", in: app)
        tapStory("next", in: app)
        scene("highlight", contains: "10 Beiträge", in: app)
        tapStory("perspective", in: app)
        scene("opening", contains: "4 Filme mit deinem Beitrag", in: app)
        capture("Persoenlich-Vorspann", in: app)
        tapStory("next", in: app)
        scene("highlight", contains: "3 Filme mit eigener Note", in: app)

        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        scene("highlight", contains: "3 Filme mit eigener Note", in: app)
        fixtureAction("year.narrow", in: app)
        waitLabel("shell.fixture.width", equals: "320", in: app)
        let small = scene("highlight", contains: "3 Filme mit eigener Note", in: app)
        XCTAssertLessThanOrEqual(small.frame.width, 321)
        capture("Persoenlich-Schmal", in: app)
        fixtureAction("year.wide", in: app)
        waitLabel("shell.fixture.width", equals: "window", in: app)
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let aspect = orientation.isLandscape ? "landscape" : "portrait"
            XCTAssertTrue(app.windows.firstMatch.wait(for: \.storyWindowAspect, toEqual: aspect, timeout: 8))
            scene("highlight", contains: "3 Filme mit eigener Note", in: app)
            XCTAssertEqual(try openingID(in: app), opening)
            if orientation.isLandscape { capture("Persoenlich-Querformat", in: app) }
        }
        XCUIDevice.shared.press(.home)
        if app.state != .runningBackgroundSuspended {
            XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8) || app.state == .runningBackgroundSuspended)
        }
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
        scene("highlight", contains: "3 Filme mit eigener Note", in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        fixtureAction("year.deselect", in: app)
        waitLabel("shell.fixture.year.selected", equals: "Abgewählt", in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
        XCTAssertFalse(app.buttons["yearInReview.personal"].exists)
        XCTAssertEqual(try openingID(in: app), opening)
    }

    @MainActor
    func testEmptyYearsDoNotStartAndReadFailureRetiresTheStory() {
        let app = launchStatistics()
        openReview(in: app)
        selectYear("2025", in: app)
        fixtureAction("year.selectC", in: app)
        waitLabel("shell.fixture.year.selected", equals: "C", in: app)
        showPersonal(in: app)
        checkVisible("personal.empty", "Für dieses Jahr gibt es noch keinen Beitrag von dir.", in: app)
        assertNoStory(in: app)
        fixtureAction("year.deselect", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        reportAction("start", in: app).tap()
        scene("opening", year: "2025", contains: "4 Filme im Club", in: app)
        XCTAssertFalse(app.buttons["yearInReview.story.perspective"].exists)
        fixtureAction("year.break", in: app)
        waitLabel("yearInReview.unavailable", equals: "Daten nicht verfügbar", in: app)
        assertNoStory(in: app)
        fixtureAction("year.restore", in: app)
        checkClub(year: "2025", films: "4 Filme", in: app)
        revealInViewport(yearControl(in: app), name: "Jahreswahl", scroll: app.scrollViews["yearInReview.scroll"],
                         in: app, attempts: 24, initiallyForward: false)
        selectYear("2026", in: app)
        fixtureAction("year.pastOnly", in: app)
        checkClub(year: "2026", films: "0 Filme", in: app)
        assertNoStory(in: app)
        capture("Leeres-Jahr", in: app)
    }

    @MainActor
    func testLargestTextBothNumbersButtonsRevealTheSelectedFilmCount() throws {
        let app = enterFromClub(largeText: true)
        let opening = try openingID(in: app)
        reportAction("numbers", in: app).tap()
        assertNumbers("films", count: "5 Filme", in: app)
        showPersonal(in: app)
        reportAction("start", in: app).tap()
        scene("opening", contains: "4 Filme mit deinem Beitrag", in: app)
        tapStory("next", in: app)
        scene("highlight", contains: "3 Filme mit eigener Note", in: app)
        tapStory("allNumbers", in: app)
        assertNumbers("personal.films", count: "4 Filme", in: app)
        XCTAssertFalse(app.staticTexts["yearInReview.films"].exists)
        XCTAssertEqual(try openingID(in: app), opening)
    }
}

private extension XCUIElement {
    @objc dynamic var storyWindowAspect: String {
        let bounds = frame
        guard !bounds.isEmpty, bounds.width != bounds.height else { return "pending" }
        return bounds.width > bounds.height ? "landscape" : "portrait"
    }
}
#endif
