import XCTest
import UIKit

extension ClubHomeThemeUITests {
    @MainActor
    func testSingleHeaderAcrossAllTabsWithBothPresets() {
        let app = launchCinema()
        let tabs = [("Club", "club"), ("Filme", "movies"), ("Entdecken", "discover"),
                    ("Statistik", "stats"), ("Einstellungen", "settings")]
        for (title, tab) in tabs {
            if tab != "club" { selectTab(title, rawValue: tab, in: app) }
            verifyTheme("redCarpet", tab: tab, in: app)
            checkSingleHeader(in: app)
            switchTo("driveIn", tab: tab, in: app)
            checkSingleHeader(in: app)
            switchTo("redCarpet", tab: tab, in: app)
            checkSingleHeader(in: app)
        }

        selectTab("Club", rawValue: "club", in: app)
        tapClub("all-responses", in: app)
        let responses = app.navigationBars["Offene Antworten"]
        XCTAssertTrue(responses.waitForExistence(timeout: 8))
        for style in ["redCarpet", "driveIn"] {
            if style == "driveIn" { switchTo(style, in: app) }
            XCTAssertTrue(responses.exists)
            XCTAssertTrue(app.buttons["shell.club.pending.\(firstPendingNightID)"].waitForExistence(timeout: 8))
            waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
            saveComparison(style, scene: "Antworten", in: app)
        }
        returnToClubHome(in: app)
        waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)

        tapClub("activity", in: app)
        let activity = app.navigationBars["Aktivität"]
        XCTAssertTrue(activity.waitForExistence(timeout: 8))
        saveComparison("driveIn", scene: "Aktivitaet", in: app)
        switchTo("redCarpet", in: app)
        XCTAssertTrue(activity.exists)
        waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
        saveComparison("redCarpet", scene: "Aktivitaet", in: app)
        returnToClubHome(in: app)
        waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)
        verifyTheme("redCarpet", in: app)
    }

    @MainActor
    func testWideNarrowWidePreservesThemedClubSlotsAndMovieSplitSelection() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideAdaptiveClub(arguments: cinemaArguments(style: "redCarpet", artwork: "success"))
        verifyTheme("redCarpet", in: app)
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        let slots = try slotIdentities(in: app)
        for style in ["redCarpet", "driveIn"] {
            if style == "driveIn" { switchTo(style, in: app) }
            waitForColumns(true, in: app)
            waitForColumns(true, section: "year", in: app)
            XCTAssertEqual(try slotIdentities(in: app), slots)
            saveComparison(style, scene: "iPad-Breit", in: app)
            app.buttons["shell.fixture.club.layout.narrow"].tap()
            waitForColumns(false, in: app)
            waitForColumns(false, section: "year", in: app)
            XCTAssertEqual(try slotIdentities(in: app), slots)
            saveComparison(style, scene: "iPad-Schmal", in: app)
            app.buttons["shell.fixture.club.layout.wide"].tap()
            waitForColumns(true, in: app)
            XCTAssertEqual(try slotIdentities(in: app), slots)
            waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
            waitLabel("shell.fixture.refreshCount", equals: "0", in: app)
        }

        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        app.buttons["shell.fixture.theme.movie"].tap()
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        for style in ["driveIn", "redCarpet"] {
            if style == "redCarpet" { switchTo(style, tab: "movies", in: app) }
            for width in ["narrow", "wide"] {
                app.buttons["shell.fixture.club.layout.\(width)"].tap()
                let layout = width == "wide" ? "twoColumns" : "compact"
                waitLabel("shell.movies.layout", equals: layout, in: app)
                verifyTheme(style, tab: "movies", in: app)
                checkSingleHeader(in: app)
                waitLabel("shell.fixture.selectedMovieID", equals: missingMovieID, in: app)
                waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
                waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
            }
        }
    }
}
