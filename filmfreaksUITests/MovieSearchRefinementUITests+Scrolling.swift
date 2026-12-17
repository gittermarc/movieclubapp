import CoreGraphics
import XCTest

extension MovieSearchRefinementUITests {
    /// Only for the first result of the isolated, relevance-ordered fixture.
    @MainActor
    func revealFirstSearchResult(_ element: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let scroll = app.scrollViews["discover.results.scroll"]
        let all = app.descendants(matching: .any)
        let context = all.matching(identifier: "shell.header").firstMatch
        let header = all.matching(identifier: "discover.search.header").firstMatch
        let scan = app.buttons["discover.search.scan"]
        let navigation = app.navigationBars.firstMatch
        let tabs = app.tabBars.firstMatch
        let keyboard = app.keyboards.firstMatch
        let sort = app.buttons["discover.search.sort"]
        let successor = app.buttons["search.result.910011.details"]
        var viewport = SearchResultViewport()
        let attempts = 12

        @MainActor func frame(_ item: XCUIElement) -> CGRect? {
            guard item.exists else { return nil }
            let rect = item.frame
            return rect.isEmpty ? nil : rect
        }

        for attempt in 0..<(attempts + 1) {
            guard let bounds = frame(window) else {
                print("TMC-PR02-FIX01 Kein messbares Fenster")
                break
            }
            guard let list = frame(scroll) else {
                print("TMC-PR02-FIX01 Kein Rahmen für discover.results.scroll")
                break
            }
            guard let scanner = frame(scan) else {
                print("TMC-PR02-FIX01 Kein Rahmen für discover.search.scan")
                break
            }
            var top = scanner.maxY
            for item in [navigation, context, header] {
                if let rect = frame(item) { top = max(top, rect.maxY) }
            }
            let tabBar = frame(tabs)
            let keys = frame(keyboard)
            guard let area = SearchResultViewport.area(
                window: bounds, scroll: list, pinnedBottom: top, tabBar: tabBar, keyboard: keys
            ) else {
                print("TMC-PR02-FIX01 Liste=\(list) Oberkante=\(top) Tabs=\(String(describing: tabBar)) "
                      + "Tastatur=\(String(describing: keys))")
                break
            }
            let target = frame(element)
            print("TMC-PR02-FIX01 nach \(attempt) Gesten Fläche=\(area) Ziel=\(String(describing: target))")
            if let target, SearchResultViewport.canHit(target, in: area), element.isHittable {
                return
            }
            guard attempt < attempts else { break }
            let step = viewport.next(in: area, target: target,
                                     toolbar: target == nil ? frame(sort) : nil,
                                     successor: target == nil ? frame(successor) : nil)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        }
        viewportEvidence("PR02-Suchergebnis", in: app)
        XCTAssertTrue(element.exists, "Ziel nach dem Scrollen nicht vorhanden. \(element)")
        XCTAssertTrue(element.isHittable, "Ziel nicht bedienbar. \(element)")
        XCTFail("Ziel liegt außerhalb der bedienbaren Trefferfläche. \(element)")
    }
}
