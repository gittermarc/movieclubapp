import CoreGraphics
import XCTest

extension ShellScrollRoute {
    /// SwiftUI may expose the list identifier on a grouping element. Resolve the
    /// scrolling ancestor of the actual first movie before measuring any gestures.
    static func visibleRows(in app: XCUIApplication, window: CGRect,
                            lists: XCUIElementQuery, movieID: String) throws -> CGRect {
        let search = app.textFields["In Gesehen suchen"].firstMatch
        let tabBar = app.tabBars.firstMatch
        let overlays = [search, tabBar].compactMap { $0.exists ? $0.frame : nil }
        var reasons: [String] = []
        for candidates in [app.collectionViews, app.tables, app.scrollViews, lists] {
            let viewport = candidates.containing(.button, identifier: movieID).firstMatch
            guard viewport.exists else { continue }
            let frame = viewport.frame
            let card = viewport.buttons.matching(identifier: movieID).firstMatch
            // A container without its own hit point must have an actionable row
            // inside its visible bounds. The measured route also checks movement.
            guard frame.height > 0, frame.width > 0, card.exists, card.isEnabled, card.isHittable else {
                reasons.append("Keine bedienbare erste Filmzeile in \(frame)")
                continue
            }
            let first = card.frame
            let column = frame.intersection(window)
            let top = max(column.minY, first.minY)
            var bottom = column.maxY
            for overlay in overlays where overlay.intersects(column) && overlay.minY > top {
                bottom = min(bottom, overlay.minY - 12)
            }
            guard !column.isEmpty, bottom - top >= 44, bottom.isFinite, top.isFinite else {
                reasons.append("Kein sichtbarer Bereich in \(frame) nach Abzug der Bedienelemente")
                continue
            }
            let area = CGRect(x: column.minX, y: top, width: column.width, height: bottom - top)
            let dragX = area.minX + area.width * dragColumn
            guard area.intersects(first), dragX >= first.minX, dragX <= first.maxX else {
                reasons.append("Die Dragspur in \(area) verfehlt die erste Filmzeile \(first)")
                continue
            }
            print("TMC-Scroll · \(viewport.elementType) · \(area) · erste Filmzeile \(first)")
            return area
        }
        let detail = reasons.isEmpty ? "Keine Liste enthält den erwarteten Film." : reasons.joined(separator: " / ")
        throw ShellMeasurementError("Die Filmliste hat keine bedienbare Scrollfläche. \(detail)")
    }
}
