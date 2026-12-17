import CoreGraphics
import XCTest

extension MovieSearchRecommendationsUITests {
    /// AX5 leaves only 157 points of usable height in the 320-point fixture.
    /// A fast swipe can skip a whole control and even unmount its lazy shelf.
    @MainActor
    func revealNarrowControl(_ element: XCUIElement, name: String, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let scroll = app.scrollViews["discover.scroll"]
        let scan = app.buttons["discover.search.scan"]
        let navigation = app.navigationBars.firstMatch
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let tabs = app.tabBars.firstMatch
        let keyboard = app.keyboards.firstMatch
        let toolbar = app.buttons["discover.refresh.all"]
        let successor = app.buttons["discover.shelf.popular.refresh"]
        var viewport = SearchResultViewport()
        let attempts = 18
        let label = "PR05-FIX02-Schmal-" + name

        @MainActor func frame(_ item: XCUIElement) -> CGRect? {
            guard item.exists else { return nil }
            let rect = item.frame
            return rect.isEmpty ? nil : rect
        }

        for attempt in 0..<(attempts + 1) {
            guard let bounds = frame(window), let list = frame(scroll), let scanner = frame(scan) else { break }
            let top = max(scanner.maxY, frame(navigation)?.maxY ?? bounds.minY, frame(header)?.maxY ?? bounds.minY)
            guard let area = SearchResultViewport.area(
                window: bounds, scroll: list, pinnedBottom: top, tabBar: frame(tabs), keyboard: frame(keyboard)
            ) else { break }
            let target = frame(element)
            print("\(label) nach \(attempt) Gesten Fläche=\(area) Ziel=\(String(describing: target))")
            if let target, SearchResultViewport.canHit(target, in: area), element.isHittable { return }
            guard attempt < attempts else { break }

            let proposed = viewport.next(in: area, target: target,
                                         toolbar: target == nil ? frame(toolbar) : nil,
                                         successor: target == nil ? frame(successor) : nil)
            let step = edgeAdjustedDrag(proposed, target: target, in: area)
            print("\(label) Zug=\(step.start.y - step.end.y) geplant=\(proposed.start.y - proposed.end.y)")
            // Stay inside the row's side padding to avoid starting on a
            // disclosure or menu. Release only after the drag has stopped.
            let x = area.maxX - 10 - bounds.minX
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: x, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: x, dy: step.end.y - bounds.minY))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        }
        viewportLog(label, scroll: scroll, inset: scan, in: app)
        viewportEvidence(label, in: app)
        XCTFail("\(label) ist in der sichtbaren Scrollfläche nicht eindeutig erreichbar.")
    }

    /// Only reveal the clipped edge of a short control. Centering it can
    /// scroll past the end of the card. The next iteration still measures
    /// the actual frame and requires the original hit test to succeed.
    private func edgeAdjustedDrag(_ step: ShellViewportGesture.Step, target: CGRect?,
                                  in area: CGRect) -> ShellViewportGesture.Step {
        guard let target, target.intersects(area), target.height <= area.height / 2 else { return step }
        let delta = step.start.y - step.end.y
        let clipped = delta > 0 ? target.maxY - area.maxY : area.minY - target.minY
        guard clipped > 0 else { return step }

        // Same 10-point drag threshold and 24-point minimum as ShellViewportGesture.
        // Leave an additional eight points between the control and the bar.
        let distance = min(abs(delta), max(24, (clipped + 10 + 8).rounded(.up)))
        let half = delta > 0 ? distance / 2 : -distance / 2
        return ShellViewportGesture.Step(
            start: CGPoint(x: step.start.x, y: area.midY + half),
            end: CGPoint(x: step.end.x, y: area.midY - half),
            fast: false
        )
    }
}
