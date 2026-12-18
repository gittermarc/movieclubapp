import CoreGraphics
import XCTest

extension MovieSearchRecommendationsUITests {
    var firstReason: String { "Vorgeschlagen zu „Nachtzug“ und „Morgenrot“" }
    var initialOrder: [Int] { (0..<12).map { 951001 + $0 } }

    func probeID(_ suffix: String) -> String { "shell.fixture.recommendations." + suffix }

    @MainActor
    func launchRecommendations(extra: [String] = []) -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-recommendations"] + extra)
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertTrue(app.scrollViews["discover.scroll"].waitForExistence(timeout: 5))
        waitOrder(initialOrder, in: app)
        return app
    }

    @MainActor
    func clubShelf(in app: XCUIApplication) -> XCUIElement {
        app.scrollViews["discover.shelf.personalizedRecommendations"]
    }

    @MainActor
    func waitProbe(_ suffix: String, _ value: String, in app: XCUIApplication,
                   file: StaticString = #filePath, line: UInt = #line) {
        waitLabel(probeID(suffix), equals: value, in: app, file: file, line: line)
    }

    /// The panel reads the entire published row, including cards outside the viewport.
    @MainActor
    func waitOrder(_ ids: [Int], in app: XCUIApplication,
                   file: StaticString = #filePath, line: UInt = #line) {
        waitProbe("order", ids.map { String($0) }.joined(separator: ","), in: app, file: file, line: line)
    }

    @MainActor
    func waitValue(_ element: XCUIElement, _ value: String,
                   file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "value == %@", value)
        let check = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [check], timeout: 5), .completed, file: file, line: line)
    }

    @MainActor
    func show(_ element: XCUIElement, name: String, in app: XCUIApplication, returning: Bool = false) {
        revealInViewport(element, name: "PR05-" + name, scroll: app.scrollViews["discover.scroll"],
                         in: app, attempts: 18, inset: app.buttons["discover.search.scan"],
                         initiallyForward: !returning)
    }

    @MainActor
    func verifyNarrowCard(in app: XCUIApplication) {
        let scroll = app.scrollViews["discover.scroll"]
        XCTAssertLessThanOrEqual(scroll.frame.width, 321)
        let shelf = clubShelf(in: app)
        let club = app.buttons["discover.club.perspective.club"]
        let personal = app.buttons["discover.club.perspective.personal"]
        let choice = app.buttons["discover.club.variety"]
        let detail = shelf.buttons["discover.movie.951001.details"]
        let reason = shelf.staticTexts["discover.club.951001.reason"]
        let evidence = shelf.buttons["discover.club.951001.evidence"]
        let add = shelf.buttons["discover.movie.951001.backlog"]
        let menu = shelf.buttons["discover.movie.951001.menu"]
        @MainActor func inspect(_ item: XCUIElement, _ name: String) {
            revealNarrowControl(item, name: name, in: app)
            let frame = item.frame
            XCTAssertGreaterThanOrEqual(frame.minX, scroll.frame.minX - 1)
            XCTAssertLessThanOrEqual(frame.maxX, scroll.frame.maxX + 1)
            XCTAssertGreaterThanOrEqual(frame.width, 44)
            XCTAssertGreaterThanOrEqual(frame.height, 44)
        }
        inspect(club, "Für-euch")
        XCTAssertEqual(club.label, "Für euch empfohlen")
        XCTAssertTrue(club.isSelected)
        inspect(personal, "Für-dich")
        XCTAssertEqual(personal.label, "Für dich empfohlen")
        XCTAssertFalse(personal.isSelected)
        XCTAssertFalse(club.frame.intersects(personal.frame))
        inspect(choice, "Abwechslung")
        XCTAssertFalse(personal.frame.intersects(choice.frame))
        XCTAssertTrue(choice.label.contains("Diesmal etwas anderes"))
        inspect(detail, "Detail")
        XCTAssertTrue(detail.label.contains("Blaue Stunde"))
        inspect(reason, "Grund")
        XCTAssertEqual(reason.label, firstReason)
        XCTAssertGreaterThan(reason.frame.height, 44)
        XCTAssertFalse(detail.frame.intersects(reason.frame))
        inspect(evidence, "Belege")
        XCTAssertFalse(reason.frame.intersects(evidence.frame))
        inspect(add, "Backlog")
        XCTAssertTrue(add.isEnabled)
        inspect(menu, "Menü")
        XCTAssertFalse(add.frame.intersects(menu.frame))
        XCTAssertTrue(menu.isEnabled)
    }
}
