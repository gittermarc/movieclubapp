import XCTest
import CoreGraphics

extension AppShellUITestCase {
    /// Keep each route's gesture budget. A measured frame takes precedence
    /// over the initial direction, including on the way back up the agenda.
    @MainActor
    @discardableResult
    func revealInViewport(_ anchor: XCUIElement, name: String, scroll: XCUIElement,
                          in app: XCUIApplication, attempts: Int, inset: XCUIElement? = nil,
                          successor: XCUIElement? = nil,
                          initiallyForward: Bool = true,
                          resolve: (@MainActor (XCUIElement) -> XCUIElement?)? = nil) -> XCUIElement {
        let window = app.windows.firstMatch
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let navigation = app.navigationBars.firstMatch
        let tabs = app.tabBars.firstMatch
        var gesture = ShellViewportGesture()
        viewportLog(name, scroll: scroll, inset: inset, in: app)
        for attempt in 0..<(attempts + 1) {
            guard scroll.exists, window.exists, inset?.exists != false else { break }
            let bounds = window.frame
            var top = bounds.minY
            if navigation.exists { top = max(top, navigation.frame.maxY) }
            if header.exists { top = max(top, header.frame.maxY) }
            if let inset { top = max(top, inset.frame.maxY) }
            guard let area = ShellViewportGesture.visibleArea(
                window: bounds, scroll: scroll.frame, pinnedBottom: top,
                tabBar: tabs.exists ? tabs.frame : nil
            ) else { break }

            var target: CGRect?
            let hasAnchor = anchor.exists
            if hasAnchor {
                let anchorFrame = anchor.frame
                if !anchorFrame.isEmpty { target = anchorFrame }
            }
            if hasAnchor, target == nil || target?.intersects(area) == true {
                let control: XCUIElement?
                if let resolve { control = resolve(anchor) } else { control = anchor }
                if let control, control.exists {
                    let frame = control.frame
                    if !frame.isEmpty { target = frame }
                    if !frame.isEmpty, area.contains(CGPoint(x: frame.midX, y: frame.midY)),
                       control.isHittable {
                        print("TMC-FIX01 \(name) erreichbar nach \(attempt) Gesten. Ziel=\(frame) Fläche=\(area)")
                        return control
                    }
                }
            }
            guard attempt < attempts else { break }
            var passedTarget = !initiallyForward
            if target == nil, let successor, successor.exists {
                let next = successor.frame
                passedTarget = !next.isEmpty && next.minY < area.midY
            }
            let step = gesture.next(in: area, target: target, passedTarget: passedTarget)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            print("TMC-FIX01 \(name) Geste \(attempt + 1) Fläche=\(area) Ziel=\(String(describing: target))")
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: step.fast ? .fast : .slow,
                        thenHoldForDuration: 0.15)
        }
        viewportLog("\(name)-Fehler", scroll: scroll, inset: inset, in: app)
        viewportEvidence("\(name)-Fehler", in: app)
        XCTFail("\(name) ist in der sichtbaren Scrollfläche nicht eindeutig erreichbar.")
        return anchor
    }
}
