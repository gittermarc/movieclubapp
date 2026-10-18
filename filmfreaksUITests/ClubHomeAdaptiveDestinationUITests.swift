import XCTest
import UIKit

final class ClubHomeAdaptiveDestinationUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testWideCompositionRetainsAllExistingEntryPointsAndTheSharedRatingHost() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideAdaptiveClub()
        for (action, title) in [("next-night", "Filmabend"), ("calendar", "Kalender"),
                                ("roulette", "Filmroulette"), ("all-responses", "Offene Antworten"),
                                ("activity", "Aktivität")] {
            tapClub(action, in: app)
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 8))
            returnToClubHome(in: app)
        }
        tapClub("rating.\(missingMovieID)", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        tapClub("yearly-goal", in: app)
        XCTAssertTrue(app.navigationBars["Ziele"].waitForExistence(timeout: 8))
        returnToClubHome(in: app)
        tapClub("insight", in: app)
        XCTAssertTrue(app.navigationBars["Statistiken"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Geschmack & Dynamik"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testPlanningProfileEmptyCollectionAndSuggestedGoalRemainDistinctInNarrowLayout() {
        let cases = [("no-night", "plan-night"), ("no-film", "next-night"),
                     ("no-profile", "choose-profile"), ("empty-members", "choose-profile"),
                     ("empty-movies", "discover"), ("goal-suggested", "yearly-goal")]
        for (scenario, action) in cases {
            let app = launchAdaptiveClub(scenario: scenario,
                arguments: ["-shell-ui-start-narrow", "-club-home-display", "compact-plain"])
            waitForColumns(false, in: app)
            let button = app.buttons["shell.club.\(action)"]
            reveal(button, in: app)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            if scenario == "no-night" {
                XCTAssertFalse(app.buttons["shell.club.next-night"].exists)
                button.tap()
                XCTAssertTrue(app.navigationBars["Kalender"].waitForExistence(timeout: 8))
            } else if scenario == "no-film" {
                XCTAssertTrue(button.label.contains("Der Film ist noch offen"))
            } else if scenario == "goal-suggested" {
                reveal(app.staticTexts["shell.club.goal-suggested"], in: app)
                XCTAssertFalse(app.staticTexts["shell.club.goal-explicit"].exists)
            } else {
                XCTAssertFalse(app.staticTexts["shell.club.ratings-complete"].exists)
            }
            app.terminate()
        }
        let members = launchAdaptiveClub(scenario: "members-unavailable", arguments: ["-shell-ui-start-narrow"])
        reveal(members.staticTexts["Die Mitglieder deiner aktuellen Gruppe werden vorbereitet."], in: members)
        XCTAssertFalse(members.staticTexts["shell.club.ratings-complete"].exists)
        XCTAssertTrue(members.buttons["content.context.member"].exists)
    }
}
