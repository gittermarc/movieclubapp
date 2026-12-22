import XCTest

/// One shell, one set of local films and two real choices in the settings tab.
final class ThemeJourneyUITests: ClubHomeUITestCase {
    enum Cinema: String, CaseIterable {
        case redCarpet, driveIn

        var title: String { self == .redCarpet ? "Red Carpet" : "Drive-In" }
        var palette: String { self == .redCarpet ? "redCarpet-dark" : "driveIn-light" }
    }

    enum Scene: String, CaseIterable {
        case club = "Club"
        case watched = "Gesehen"
        case backlog = "Backlog"
        case discover = "Entdecken"
        case detail = "Details"
        case rating = "Bewertung"
        case statistics = "Statistik"
        case appearance = "Darstellung"
    }

    private var captured = Set<String>()

    @MainActor
    func testBothCinemaPresetsAcrossAllTabsInOneSession() {
        captured.removeAll()
        let app = launchClub(arguments: ["-shell-ui-display-persistence", "-shell-ui-scroll-viewport",
                                         "-club-home-artwork", "success"])
        waitLabel("shell.fixture.selectedTab", equals: "club", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        let palette = app.staticTexts["shell.fixture.theme.resolved"]
        XCTAssertTrue(palette.waitForExistence(timeout: 5))
        XCTAssertTrue(["standard-light", "standard-dark"].contains(palette.label))
        let original = context(in: app)
        let night = app.buttons["shell.club.next-night"]
        XCTAssertTrue(night.waitForExistence(timeout: 8))
        let announcement = night.label

        openAppearance(in: app)
        for cinema in Cinema.allCases {
            choose(cinema, in: app)
            XCTAssertEqual(context(in: app), original)
            visitClub(cinema, announcement: announcement, in: app)
            visitCollection(cinema, in: app)
            visitDiscovery(cinema, in: app)
            visitStatistics(cinema, in: app)
            returnToAppearance(cinema, in: app)
            XCTAssertEqual(context(in: app), original)
            XCTAssertEqual(app.state, .runningForeground)
        }
        XCTAssertEqual(captured.count, Scene.allCases.count * Cinema.allCases.count)
    }

    @MainActor
    private func context(in app: XCUIApplication) -> [String] {
        ["storeIdentity", "activationID", "groupID", "profileName", "club.ratingRevision"].map { key in
            let status = app.staticTexts["shell.fixture." + key]
            XCTAssertTrue(status.waitForExistence(timeout: 5), key)
            XCTAssertFalse(status.label.isEmpty, key)
            return status.label
        }
    }

    @MainActor
    func visit(_ title: String, tab: String, cinema: Cinema, in app: XCUIApplication) {
        selectTab(title, rawValue: tab, in: app)
        waitLabel("shell.fixture.theme.resolved", equals: cinema.palette, in: app)
    }

    @MainActor
    func record(_ scene: Scene, _ cinema: Cinema, in app: XCUIApplication) {
        let name = "TMC-THEMES-PR12-\(cinema.rawValue)-\(scene.rawValue)"
        XCTAssertTrue(captured.insert(name).inserted, name)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
