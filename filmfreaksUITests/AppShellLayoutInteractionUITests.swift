import XCTest
import UIKit

final class AppShellLayoutInteractionUITests: AppShellLayoutUITestCase {
    @MainActor
    func testCalendarMonthButtonsWorkBelowContextAndProposeStaysInTheNativeToolbar() {
        XCUIDevice.shared.orientation = .portrait
        let app = launchShell()
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        assertBelowContext(element("movieNight.planning.section", in: app), in: app)
        let next = app.buttons["movieNight.calendar.next"]
        let previous = app.buttons["movieNight.calendar.previous"]
        let today = app.buttons["movieNight.calendar.today"]
        assertBelowContext(next, in: app)
        assertBelowContext(previous, in: app)
        let month = app.staticTexts["movieNight.calendar.month"]
        let original = month.label
        next.tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", original), object: month)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 5), .completed)
        previous.tap()
        waitLabel("movieNight.calendar.month", equals: original, in: app)
        next.tap()
        XCTAssertTrue(today.isEnabled)
        today.tap()
        waitLabel("movieNight.calendar.month", equals: original, in: app)
        let propose = app.buttons["movieNight.calendar.propose"]
        XCTAssertTrue(propose.exists && propose.isHittable)
        XCTAssertLessThanOrEqual(propose.frame.maxY, element("shell.header", in: app).frame.minY + 1)
        propose.tap()
        XCTAssertTrue(app.navigationBars["Filmabend vorschlagen"].waitForExistence(timeout: 5))
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.navigationBars["Filmabend vorschlagen"].waitForNonExistence(timeout: 5))
        assertContext(in: app)
    }

    @MainActor
    func testDiscoveryKeyboardRotationAndTabRoundTripsPreserveSearchWithoutCoveringItsField() {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchShell(arguments: ["-shell-ui-keyboard-viewport"])
        selectTab("Entdecken", rawValue: "discover", in: app)
        let search = app.textFields["discover.search.field"]
        assertBelowContext(search, in: app)
        let initialY = search.frame.minY
        search.tap()
        search.typeText("Layoutprüfung")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        assertBelowContext(search, in: app)
        XCTAssertEqual(search.frame.minY, initialY, accuracy: 2)
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            logKeyboardLayout(in: app)
            assertBelowContext(search, in: app)
            let keyboard = app.keyboards.firstMatch
            XCTAssertTrue(keyboard.exists)
            if keyboard.exists {
                XCTAssertFalse(keyboard.frame.isEmpty)
                XCTAssertFalse(search.frame.intersects(keyboard.frame))
            }
            XCTAssertEqual(search.value as? String, "Layoutprüfung")
        }
        search.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        selectTab("Filme", rawValue: "movies", in: app)
        selectTab("Entdecken", rawValue: "discover", in: app)
        assertBelowContext(search, in: app)
        XCTAssertEqual(search.value as? String, "Layoutprüfung")
    }

    @MainActor
    private func logKeyboardLayout(in app: XCUIApplication) {
        let all = app.descendants(matching: .any)
        let header = all.matching(identifier: "shell.header").firstMatch
        let searchHeader = all.matching(identifier: "discover.search.header").firstMatch
        let panel = all.matching(identifier: "shell.fixture.search.panel").firstMatch
        @MainActor func rect(_ item: XCUIElement) -> String {
            item.exists ? String(describing: item.frame) : "fehlt"
        }
        print("TMC-PR02-FIX06 Fenster=\(rect(app.windows.firstMatch)) Testleiste=\(rect(panel)) "
              + "Navigation=\(rect(app.navigationBars["Entdecken"])) Kopf=\(rect(header)) "
              + "Suche=\(rect(app.textFields["discover.search.field"])) Tastatur=\(rect(app.keyboards.firstMatch)) "
              + "Suchkopf=\(rect(searchHeader)) Tabbar=\(rect(app.tabBars.firstMatch))")
        viewportEvidence("PR02-Tastatur-\(XCUIDevice.shared.orientation.rawValue)", in: app)
    }

    @MainActor
    func testSettingsNativeSearchAndPushedAppearanceEachHaveOneSeparatedContext() {
        let app = launchShell()
        selectTab("Einstellungen", rawValue: "settings", in: app)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Darstellung")
        let header = assertContext(in: app)
        XCTAssertFalse(search.frame.intersects(header.frame))
        let appearance = app.buttons["settings.display"]
        reveal(appearance, in: app)
        appearance.tap()
        XCTAssertTrue(app.navigationBars["Darstellung"].waitForExistence(timeout: 5))
        assertContext(in: app)
        openGlobalMenu(in: app)
        let globalSearch = app.buttons["shell.global.search"]
        XCTAssertTrue(globalSearch.waitForExistence(timeout: 5))
        globalSearch.tap()
        waitLabel("shell.fixture.selectedTab", equals: "discover", in: app)
        XCTAssertTrue(app.textFields["discover.search.field"].isHittable)
    }

    @MainActor
    func testTimelineFilmDestinationKeepsItsOwnContextBelowTheNativeBackButton() {
        let app = launchShell()
        openGlobalDestination("Timeline", navigationTitle: "Timeline", in: app)
        assertContext(in: app)
        let date = DateFormatter()
        date.locale = Locale(identifier: "de_DE")
        date.calendar = .current
        date.timeZone = .current
        date.dateStyle = .medium
        date.timeStyle = .none
        // The current year is always offered, even when it contains no films.
        // Select the fixture's viewing year, independent of the year of release.
        let watchedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let year = app.buttons[String(Calendar.current.component(.year, from: watchedDate))]
        XCTAssertTrue(year.waitForExistence(timeout: 5))
        reveal(year, in: app)
        year.tap()
        let watched = date.string(from: watchedDate)
        let movie = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@", "Lokaler Shell-Testfilm, 2026, \(watched)")).firstMatch
        reveal(movie, in: app)
        movie.tap()
        XCTAssertTrue(app.navigationBars["Lokaler Shell-Testfilm"].waitForExistence(timeout: 5))
        assertContext(in: app)
        let back = app.navigationBars["Lokaler Shell-Testfilm"].buttons.element(boundBy: 0)
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(app.navigationBars["Timeline"].waitForExistence(timeout: 5))
        assertContext(in: app)
    }
}
