import CoreGraphics
import XCTest

extension AppShellUITestCase {
    /// With large text the seventh entry can be below the visible menu.
    /// A press and drag over a native menu can select a different action.
    @MainActor
    func revealStatisticsMenuEntry(_ target: XCUIElement, in app: XCUIApplication) {
        let rows = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND identifier != %@ AND identifier != %@",
            "shell.global.", "shell.global.menu", "shell.global.search"
        ))
        let afterOverview = ["shell.global.taste", "shell.global.timeline", "shell.global.goals"]
        for step in 0..<4 {
            if target.exists && target.isHittable { return }
            let visible = rows.allElementsBoundByIndex.filter(\.isHittable)
                .map { (element: $0, id: $0.identifier, y: $0.frame.midY) }
                .sorted { $0.y < $1.y }
            let back = visible.contains { afterOverview.contains($0.id) }
            let ids = visible.map { $0.id }.joined(separator: ",")
            print("TMC-PR02-FIX10 Statistikmenü Schritt=\(step + 1) Zeilen=\(ids) zurück=\(back)")
            guard let first = visible.first, let last = visible.last, last.y - first.y > 40 else { return }
            // The outermost row may only be partly exposed. Start a native
            // swipe on an interior row and query the menu again after motion.
            let anchor = visible[visible.count / 2].element
            if back { anchor.swipeDown(velocity: .slow) } else { anchor.swipeUp() }
        }
    }
}
