#if targetEnvironment(simulator)
import XCTest

extension YearInReviewAcceptanceUITests {
    @MainActor
    func testRedCarpetClubAndDriveInPersonalCardJourneys() throws {
        try checkThemedJourney("redCarpet", personal: false)
        try checkThemedJourney("driveIn", personal: true)
    }

    @MainActor
    private func checkThemedJourney(_ theme: String, personal: Bool) throws {
        // Same local history and posters as the denied ticket fixture.
        // Neither appearance grants permission to export a cover.
        let app = launchShell(arguments: [
            "-shell-ui-year-in-review", "-shell-ui-year-posters", "-shell-ui-stats-theme", theme
        ])
        defer { app.terminate() }
        waitTicketValue(app.staticTexts["shell.fixture.ready"], equals: theme)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertFalse(app.buttons["shell.fixture.year.revokeCover"].exists)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitTicketValue(app.staticTexts["stats.snapshot.state"], equals: "available")
        openReview(in: app)
        let opening = try openingID(in: app)
        checkClub(year: "2026", films: "5 Filme", in: app)
        if personal {
            waitLabel("shell.fixture.year.selected", equals: "A", in: app)
            showPersonal(in: app)
        }

        reportAction("start", in: app).tap()
        scene("opening", contains: personal ? "4 Filme mit deinem Beitrag" : "5 Filme im Club", in: app)
        jumpToChapter("finale", in: app)
        scene("finale", contains: "Jahreskarte", in: app)
        tapStory("card", in: app)
        if personal { chooseGeometry(.story, from: .card, in: app) }
        verifyHandoff(personal: personal, withCover: false, in: app)
        let preview = XCTAttachment(screenshot: app.screenshot())
        preview.name = "TMC-THEMES-PR10-Filmjahr-\(theme)-\(personal ? "Story" : "Karte")"
        preview.lifetime = .keepAlways
        add(preview)

        closeCardAndShowNumbers(personal: personal, in: app)
        XCTAssertEqual(try openingID(in: app), opening)
        waitTicketValue(app.staticTexts["shell.fixture.ready"], equals: theme)
    }
}
#endif
