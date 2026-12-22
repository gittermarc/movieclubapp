import XCTest

extension MovieLibraryThemeUITests {
    @MainActor
    func launchLibraryScene(_ scenario: String = "regular") -> XCUIApplication {
        let app = launchShell(arguments: ["-shell-ui-library-display", scenario, "-shell-ui-start-narrow"])
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        expectTheme("redCarpet", in: app)
        if scenario == "regular" { assertCollection(in: app) }
        return app
    }

    @MainActor
    func libraryMode(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let picker = app.descendants(matching: .any).matching(identifier: "content.list.mode").firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        return picker.buttons[name]
    }

    @MainActor
    func expectTheme(_ style: String, in app: XCUIApplication) {
        let marker = style == "redCarpet" ? "redCarpet-dark" : "driveIn-light"
        waitLabel("shell.fixture.theme.resolved", equals: marker, in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
    }

    @MainActor
    func toggleTheme(to style: String, in app: XCUIApplication) {
        let button = app.buttons["shell.fixture.library.theme"]
        XCTAssertTrue(button.isHittable)
        button.tap()
        expectTheme(style, in: app)
    }

    @MainActor
    func chooseLibraryOption(_ id: String, menu: String, label: String, in app: XCUIApplication) {
        let trigger = app.buttons["content.controls.\(menu)"]
        XCTAssertTrue(trigger.waitForExistence(timeout: 5))
        XCTAssertTrue(trigger.isHittable)
        trigger.tap()
        let exact = app.descendants(matching: .any).matching(identifier: id).firstMatch
        let item = exact.waitForExistence(timeout: 3) ? exact : app.buttons[label].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
    }

    @MainActor
    func expectValue(_ value: String, of element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 5), .completed, value)
    }

    @MainActor
    func expectLabel(_ text: String, on element: XCUIElement, present: Bool = true) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        let predicate = NSPredicate(format: present ? "label CONTAINS %@" : "NOT (label CONTAINS %@)", text)
        let condition = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 5), .completed, "\(text) · \(element.label)")
    }

    @MainActor
    func captureLibrary(_ style: String, _ scene: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "TMC-Themes-PR05-\(style)-\(scene)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
