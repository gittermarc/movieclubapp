import XCTest

extension AppShellUITestCase {
    /// Verify the actual sort before opening the menu. Some native menus
    /// expose an empty action value even for the selected item.
    @MainActor
    func assertDescendingTitles(in app: XCUIApplication,
                                file: StaticString = #filePath, line: UInt = #line) {
        let menu = app.buttons["content.controls.filterSort"]
        XCTAssertEqual(menu.value as? String, "Ausgewählt: Titel Z–A", file: file, line: line)
        menu.tap()
        let option = app.buttons["content.sort.titleZA"]
        XCTAssertTrue(option.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertEqual(option.label, "Titel Z–A", file: file, line: line)
        let others = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND identifier != %@", "content.sort.", "content.sort.titleZA"
        )).allElementsBoundByIndex
        XCTAssertFalse(others.isEmpty, file: file, line: line)
        for other in others {
            XCTAssertNotEqual(other.value as? String, "Ausgewählt", file: file, line: line)
            XCTAssertFalse(other.isSelected, file: file, line: line)
        }
        if option.value as? String != "" {
            XCTAssertEqual(option.value as? String, "Ausgewählt", file: file, line: line)
        }
    }
}
