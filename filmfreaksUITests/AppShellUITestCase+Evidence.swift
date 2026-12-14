import XCTest

extension AppShellUITestCase {
    /// Fixture screenshots and the hierarchy stay local in the result bundle.
    /// Keep the export log free of labels, stored identities and other values.
    @MainActor
    func viewportEvidence(_ name: String, in app: XCUIApplication) {
        guard app.state == .runningForeground else { return }
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TMC-FIX01-\(name)"
        image.lifetime = .deleteOnSuccess
        add(image)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "TMC-FIX01-\(name)-Elemente"
        tree.lifetime = .deleteOnSuccess
        add(tree)
    }

    @MainActor
    func viewportLog(_ name: String, scroll: XCUIElement, inset: XCUIElement?,
                     in app: XCUIApplication) {
        @MainActor func frame(_ element: XCUIElement?) -> String {
            guard let element, element.exists else { return "fehlt" }
            return String(describing: element.frame)
        }
        let all = app.descendants(matching: .any)
        let panel = all.matching(identifier: "shell.fixture.calendar.panel").firstMatch
        let header = all.matching(identifier: "shell.header").firstMatch
        print("TMC-FIX01 \(name) Fenster=\(frame(app.windows.firstMatch)) Panel=\(frame(panel)) "
              + "Navigation=\(frame(app.navigationBars.firstMatch)) Kontext=\(frame(header)) "
              + "Bereich=\(frame(inset)) Liste=\(frame(scroll)) Tabs=\(frame(app.tabBars.firstMatch))")
    }
}
