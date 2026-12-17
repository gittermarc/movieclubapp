import CoreGraphics
import XCTest

extension AppShellUITestCase {
    /// Keep drags clear of the test strip, the sticky header and the tab bar.
    /// A slow stop also avoids jumping past a lazily created row.
    @MainActor
    func revealByScrolling(_ element: XCUIElement, in app: XCUIApplication,
                          attempts: Int, initiallyForward: Bool = true,
                          scroll: XCUIElement? = nil, inset: XCUIElement? = nil) {
        if app.launchArguments.contains("-shell-ui-scroll-viewport"),
           app.launchArguments.contains("-club-home-ui-test"),
           let owner = ClubScrollViewport.owner(in: app, dashboard: scroll) {
            revealClubTarget(element, in: app, owner: owner, attempts: attempts)
            return
        }
        let window = app.windows.firstMatch
        let surface = scroll ?? window
        let bounds = surface.frame.intersection(window.frame)
        guard !bounds.isEmpty else {
            XCTFail("Keine sichtbare Scrollfläche für \(element).")
            return
        }
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let bar = app.navigationBars.firstMatch
        let tabs = app.tabBars.firstMatch
        let keyboard = app.keyboards.firstMatch
        var top = bounds.minY
        var bottom = bounds.maxY
        if bar.exists { top = max(top, bar.frame.maxY) }
        if header.exists, !app.sheets.firstMatch.exists {
            top = max(top, header.frame.maxY)
        }
        if let inset, inset.exists { top = max(top, inset.frame.maxY) }
        if tabs.exists, tabs.frame.minY > bounds.midY { bottom = min(bottom, tabs.frame.minY) }
        if keyboard.exists, keyboard.frame.height > 0 { bottom = min(bottom, keyboard.frame.minY) }
        let height = bottom - top
        let middle = (top + bottom) / 2
        let origin = surface.coordinate(withNormalizedOffset: .zero)
        let x = bounds.midX - surface.frame.minX
        let y = top - surface.frame.minY
        let upper = origin.withOffset(CGVector(dx: x, dy: y + height * 0.28))
        let lower = origin.withOffset(CGVector(dx: x, dy: y + height * 0.72))
        var forward = initiallyForward
        for _ in 0..<attempts {
            if let scroll, !scroll.exists { break }
            if element.exists {
                let target = element.frame
                if !target.isEmpty {
                    if target.midY >= top, target.midY <= bottom, target.intersects(bounds),
                       element.isHittable { return }
                    forward = target.midY > middle
                }
            }
            guard height > 44 else { break }
            let start = forward ? lower : upper
            start.press(forDuration: 0.1, thenDragTo: forward ? upper : lower,
                        withVelocity: .fast, thenHoldForDuration: 0.15)
        }
        XCTAssertTrue(element.exists, "Ziel nach dem Scrollen nicht vorhanden. \(element)")
        XCTAssertTrue(element.isHittable, "Ziel nicht bedienbar. \(element) im Bereich \(top) bis \(bottom)")
    }
}
