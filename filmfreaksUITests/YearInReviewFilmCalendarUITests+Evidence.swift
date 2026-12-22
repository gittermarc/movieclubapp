#if targetEnvironment(simulator)
import CoreGraphics
import Foundation
import XCTest

@MainActor
extension YearInReviewStoryUIFlow where Self: AppShellUITestCase {
    func launchPosters(missing: Bool = false, clubOption: String? = nil) -> XCUIApplication {
        let mode = missing ? "-shell-ui-year-missing" : "-shell-ui-year-posters"
        let extra = clubOption.map { ["-shell-ui-year-club-" + $0] } ?? []
        let app = launchShell(arguments: ["-shell-ui-year-in-review", mode] + extra)
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        selectTab("Statistik", rawValue: "stats", in: app)
        waitLabel("shell.fixture.statsPathCount", equals: "0", in: app)
        let status = app.staticTexts["stats.snapshot.state"]
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "available"),
                                              object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 8), .completed)
        waitLabel("shell.fixture.year.posterReads", equals: "0", in: app)
        waitLabel("shell.fixture.year.posterRequests", equals: "0", in: app)
        openReview(in: app)
        return app
    }

    func waitForPosters(_ ready: Int, of total: Int, on element: XCUIElement) {
        let noun = total == 1 ? "Plakat" : "Plakaten"
        let expected = "\(ready) von \(total) \(noun)"
        let update = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected),
                                               object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [update], timeout: 8), .completed, expected)
    }
}

@MainActor
extension YearInReviewAcceptanceChecks where Self: AppShellUITestCase {
    func checkMontage(_ titles: [String], missing: Bool = false, in app: XCUIApplication) {
        let preview = app.descendants(matching: .any).matching(identifier: "yearInReview.story.montage").firstMatch
        // The small fan is decorative, so only its adjacent start control needs to accept a tap.
        _ = reportAction("start", in: app)
        XCTAssertTrue(preview.waitForExistence(timeout: 8))
        let visible = app.scrollViews["yearInReview.scroll"].frame.intersection(app.windows.firstMatch.frame)
        XCTAssertGreaterThan(preview.frame.intersection(visible).height, 44)
        waitForPosters(missing ? 0 : titles.count, of: titles.count, on: preview)
        let reads = app.staticTexts["shell.fixture.year.posterReads"]
        let started = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", "0"), object: reads)
        XCTAssertEqual(XCTWaiter.wait(for: [started], timeout: 8), .completed)
        assertTitles(titles, on: preview)
    }

    func assertTitles(_ titles: [String], on element: XCUIElement) {
        let label = element.label
        for title in ["Brücke", "Hafen", "Flut", "Nebel", "Licht", "Ohne Datum", "Deich", "Sand", "Strand", "Eis"] {
            let count = label.components(separatedBy: title).count - 1
            XCTAssertEqual(count, titles.contains(title) ? 1 : 0, label)
        }
    }

    func checkChoices(_ months: [Int], in app: XCUIApplication) {
        let prefix = "yearInReview.story.month."
        let controls = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        let identifiers = controls.allElementsBoundByAccessibilityElement.map(\.identifier)
        XCTAssertEqual(identifiers, months.map { prefix + String($0) })
    }

    func checkMonth(_ month: String, number: Int, year: String = "2026", days: [String], lead: String,
                    missing: Bool = false, in app: XCUIApplication) {
        let stage = scene("calendar", year: year, contains: month, in: app)
        waitForPosters(missing ? 0 : days.count, of: days.count, on: stage)
        XCTAssertTrue(stage.label.contains(lead), stage.label)
        if lead == "Filmmonat" { XCTAssertFalse(stage.label.contains("Stärkster Monat")) }
        let active = app.buttons["yearInReview.story.month.\(number)"]
        XCTAssertTrue(active.wait(for: \.isSelected, toEqual: true, timeout: 8))
        let prefix = "yearInReview.story.calendar.film."
        for (index, label) in days.enumerated() {
            waitLabel(prefix + String(index), equals: label, in: app)
        }
        let rows = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
        XCTAssertEqual(rows.allElementsBoundByAccessibilityElement.map(\.label), days)
    }
}

@MainActor
extension YearInReviewFilmCalendarUITests {
    func capturePosters(_ name: String, in app: XCUIApplication) {
        waitLabel("shell.fixture.network", equals: "offline", in: app)
        XCTAssertEqual(app.state, .runningForeground)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-Filmjahr-PR03-\(name)"
        image.lifetime = .keepAlways
        add(image)
    }
}
#endif
