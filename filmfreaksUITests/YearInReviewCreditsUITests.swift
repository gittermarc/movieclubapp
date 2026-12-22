#if targetEnvironment(simulator)
import Foundation
import XCTest

/// Real personal navigation and real image admission, backed exclusively by
/// local credits and illustrated monograms in this opt-in simulator session.
final class YearInReviewCreditsUITests: AppShellUITestCase, YearInReviewStoryUIFlow {
    @MainActor
    func testPersonalCastAndDirectorSwitchTheirFilmsWithoutChangingTheCard() throws {
        let app = launchPosters(clubOption: "credits")
        let opening = try openingID(in: app)
        enterCredits(in: app)
        checkCredits(.liv, in: app)
        captureCredits("Liv-Berg", in: app)
        tapStory("credits.person.1", in: app)
        checkCredits(.jonas, in: app)
        captureCredits("Jonas-Bell", in: app)
        tapStory("credits.role.directors", in: app)
        checkCredits(.ada, in: app)
        captureCredits("Ada-Winter", in: app)
        requests(in: app)
        checkCardAfterCredits(in: app)
        XCTAssertEqual(try openingID(in: app), opening)
    }

    @MainActor
    func testRapidSelectionLeavesOnlyTheLastFilmsAndOriginalNumbers() {
        let app = launchPosters(clubOption: "credits")
        enterCredits(in: app)
        checkCredits(.liv, in: app)
        // Do not wait for any intermediate image completion.
        for index in [1, 0, 1, 0, 1] {
            app.buttons["yearInReview.story.credits.person.\(index)"].tap()
        }
        checkCredits(.jonas, in: app)
        requests(in: app)
        tapStory("allNumbers", in: app)
        assertNumbers("personal.films", count: "4 Filme", in: app)
        checkVisible("personal.average", "7,667 von 10", in: app)
        checkVisible("personal.director.0", "Ada Winter · 2 Filme", in: app)
        checkVisible("personal.director.coverage", "Filme mit Angaben · 2 von 4", in: app)
        checkVisible("personal.cast.0", "Liv Berg · 3 Filme", in: app)
        checkVisible("personal.cast.1", "Jonas Bell · 3 Filme", in: app)
        checkVisible("personal.cast.coverage", "Filme mit Angaben · 4 von 4", in: app)
        requests(in: app)
    }

    @MainActor
    func testMissingPostersAndPortraitsRequireConsentForExactlyTheVisibleRole() {
        let app = launchPosters(missing: true, clubOption: "credits")
        enterCredits(in: app)
        checkNotice(.liv, in: app)
        checkCredits(.liv, images: .missing, in: app)
        requests(in: app)
        captureCredits("Ohne-Bilder", in: app)
        tapStory("load", in: app)
        checkCredits(.liv, in: app)
        requests(ids: "66001,66002", photos: "66001,66002", posters: 3, in: app)
        captureCredits("Nachgeladen", in: app)
        tapStory("credits.role.directors", in: app)
        checkNotice(.ada, in: app)
        checkCredits(.ada, images: .missing, in: app)
        requests(ids: "66001,66002", photos: "66001,66002", posters: 3, in: app)
    }

    @MainActor
    func testLateDirectorPathIsCancelledAcrossProfileRoundTripAndCannotTriggerAPhoto() throws {
        let app = launchPosters(clubOption: "creditsHold")
        let opening = try openingID(in: app)
        enterCredits(in: app)
        checkNotice(.liv, in: app)
        checkCredits(.liv, images: .posters, in: app)
        tapStory("credits.role.directors", in: app)
        checkNotice(.ada, in: app)
        checkCredits(.ada, images: .posters, in: app)
        requests(in: app)
        tapStory("load", in: app)
        releaseState("held", in: app)
        requests(ids: "66003", in: app)
        for code in ["B", "A"] {
            fixtureAction("year.select" + code, in: app)
            checkClub(year: "2026", films: "5 Filme", in: app)
            checkProfile(code, selected: code, in: app)
            XCTAssertFalse(app.scrollViews["yearInReview.story.scroll"].exists)
            XCTAssertFalse(app.buttons["yearInReview.story.load"].exists)
        }
        // Same profile, year, chapter and person again, under a fresh activation.
        enterCredits(in: app)
        tapStory("credits.role.directors", in: app)
        checkNotice(.ada, in: app)
        fixtureAction("year.releasePerson", in: app)
        releaseState("returned", in: app)
        requests(ids: "66003", cancelled: true, in: app)
        checkCredits(.ada, images: .posters, in: app)
        checkNotice(.ada, in: app)
        XCTAssertEqual(try openingID(in: app), opening)
    }

    @MainActor
    func testLargestTextAndReducedMotionKeepBothRolesAndEveryTitleReachable() {
        let app = launchPosters(clubOption: "creditsAccessible")
        enterCredits(large: true, in: app)
        checkCredits(.liv, large: true, in: app)
        exposeTitles(.liv, in: app)
        creditButton("credits.person.1", large: true, in: app).tap()
        checkCredits(.jonas, large: true, in: app)
        captureCredits("Grosse-Schrift", in: app)
        exposeTitles(.jonas, in: app)
        creditButton("credits.role.directors", large: true, in: app).tap()
        checkCredits(.ada, large: true, in: app)
        exposeTitles(.ada, in: app)
        creditButton("credits.role.cast", large: true, in: app).tap()
        XCTAssertTrue(app.buttons["yearInReview.story.credits.person.0"].waitForExistence(timeout: 8))
        requests(in: app)
    }
}
#endif
