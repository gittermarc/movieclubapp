import XCTest

extension DisplaySettingsRelaunchUITests {
    @MainActor
    func revealYearSwitch(in app: XCUIApplication, phase: String) -> XCUIElement {
        let list = app.descendants(matching: .any).matching(identifier: "appearance.list").firstMatch
        let found = list.waitForExistence(timeout: 5)
        if !found { viewportEvidence("\(phase)-Liste", in: app) }
        XCTAssertTrue(found, "Darstellungsliste fehlt.")
        let rows = list.descendants(matching: .any)
        // A synthesized List cell may expose only the German control label.
        // Match it exactly and only inside the identified settings list.
        let year = NSPredicate(format: "identifier == %@ OR label == %@",
                               "appearance.showMovieYearInLists", "Erscheinungsjahr anzeigen")
        let anchor = rows.matching(year).firstMatch
        let next = rows.matching(identifier: "appearance.showWatchedDate").firstMatch
        let control = revealInViewport(anchor, name: phase, scroll: list, in: app,
                                       attempts: 12, successor: next) { row in
            // SwiftUI can expose the ID on the switch, its row or a label
            // inside a cell. Never fall back to an arbitrary nearby switch.
            if let nested = self.uniqueSwitch(in: row) { return nested }
            if row.elementType == .switch, row.switches.count == 0 { return row }
            let cells = list.cells.containing(year)
            guard cells.count == 1 else { return nil }
            return self.uniqueSwitch(in: cells.firstMatch)
        }
        viewportEvidence(phase, in: app)
        XCTAssertTrue(control.exists)
        XCTAssertTrue(control.isHittable)
        XCTAssertEqual(control.elementType, .switch)
        return control
    }

    @MainActor
    private func uniqueSwitch(in container: XCUIElement) -> XCUIElement? {
        // A switch wrapper may itself contain a native switch. Use the leaf
        // for the value check, the tap and the subsequent predicate.
        let switches = container.switches
        let count = switches.count
        if count == 1 { return switches.firstMatch }
        guard count > 1 else { return nil }
        let leaves = switches.allElementsBoundByIndex.filter { $0.switches.count == 0 }
        return leaves.count == 1 ? leaves.first : nil
    }
}
