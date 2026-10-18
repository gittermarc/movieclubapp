import XCTest
import UIKit

final class ClubHomeAdaptiveCompositionUITests: ClubHomeAdaptiveUITestCase {
    @MainActor
    func testNarrowWindowKeepsTheCompleteReadingOrderAndAccessibleNativeTargets() throws {
        let app = launchAdaptiveClub(arguments: ["-shell-ui-start-narrow", "-club-home-artwork", "success"])
        waitForColumns(false, in: app)
        waitForColumns(false, section: "year", in: app)
        let night = try sample("night", in: app)
        let personal = try sample("personal", in: app)
        let activity = try sample("activity", in: app)
        let year = try sample("year", in: app)
        XCTAssertEqual(night.x, personal.x, accuracy: 1)
        XCTAssertGreaterThanOrEqual(personal.y, night.y + night.height)
        XCTAssertGreaterThanOrEqual(activity.y, personal.y + personal.height)
        XCTAssertGreaterThanOrEqual(year.y, activity.y + activity.height)
        for action in ["next-night", "calendar", "roulette", "rating.\(missingMovieID)",
                       "all-responses", "activity", "yearly-goal", "insight"] {
            let button = app.buttons["shell.club.\(action)"]
            reveal(button, in: app)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            XCTAssertLessThanOrEqual(button.frame.width, app.windows.firstMatch.frame.width)
        }
    }

    @MainActor
    func testWideNarrowWideAndNormalTabRoundTripsKeepTheSameSlotsAndReadOnlyData() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideAdaptiveClub(arguments: ["-club-home-artwork", "success", "-club-home-avatars", "success"])
        let identities = try slotIdentities(in: app)
        let store = app.staticTexts["shell.fixture.storeIdentity"].label
        let night = try sample("night", in: app)
        let personal = try sample("personal", in: app)
        XCTAssertEqual(night.y, personal.y, accuracy: 1)
        XCTAssertGreaterThan(personal.x, night.x + night.width)
        XCTAssertNotEqual(night.height, personal.height)
        fixtureAction("club.read-baseline", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "baseline", in: app)
        for _ in 0..<2 {
            app.buttons["shell.fixture.club.layout.narrow"].tap()
            waitForColumns(false, in: app)
            XCTAssertEqual(try slotIdentities(in: app), identities)
            app.buttons["shell.fixture.club.layout.wide"].tap()
            waitForColumns(true, in: app)
            XCTAssertEqual(try slotIdentities(in: app), identities)
        }
        selectTab("Einstellungen", rawValue: "settings", in: app)
        selectTab("Club", rawValue: "club", in: app)
        XCTAssertEqual(try slotIdentities(in: app), identities)
        reveal(app.buttons["shell.club.yearly-goal"], in: app)
        fixtureAction("club.read-compare", in: app)
        waitLabel("shell.fixture.club.read-state", equals: "unchanged", in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, store)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "shell.header").count, 1)
    }

    @MainActor
    func testChangingToAccessibilityTypeKeepsSlotsAndStacksBothPairsEvenInAWideWindow() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideAdaptiveClub()
        let identities = try slotIdentities(in: app)
        app.buttons["shell.fixture.club.layout.text"].tap()
        waitForColumns(false, in: app)
        waitForColumns(false, section: "year", in: app)
        XCTAssertEqual(try slotIdentities(in: app), identities)
        tapClub("rating.\(missingMovieID)", in: app)
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 8))
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        app.buttons["shell.fixture.club.layout.text"].tap()
        waitForColumns(true, in: app)
        XCTAssertEqual(try slotIdentities(in: app), identities)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testRealIPadRotationPreservesClubSlotsAndTheSingleSharedRatingDraft() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideAdaptiveClub()
        let identities = try slotIdentities(in: app)
        let store = app.staticTexts["shell.fixture.storeIdentity"].label
        for orientation in [UIDeviceOrientation.portrait, .landscapeRight] {
            XCUIDevice.shared.orientation = orientation
            let content = try sample("dashboard", in: app)
            waitForColumns(content.width >= 720, in: app)
            waitForColumns(content.width >= 660, section: "year", in: app)
            XCTAssertEqual(try slotIdentities(in: app), identities)
            waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        }
        tapClub("rating.\(missingMovieID)", in: app)
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Mein Club-Entwurf übersteht die iPad-Drehung.")
        for orientation in [UIDeviceOrientation.portrait, .landscapeRight] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(app.buttons["rating.editor.close"].exists)
            XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
            XCTAssertEqual(comment.value as? String, "Mein Club-Entwurf übersteht die iPad-Drehung.")
        }
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, store)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
    }
}
