import CoreGraphics

/// One drag in window coordinates. Recalculate the viewport after every drag.
struct ShellViewportGesture {
    struct Step {
        let start: CGPoint
        let end: CGPoint
        let fast: Bool
    }

    private var limit: CGFloat = 0.72
    private var lastOffset: CGFloat?
    private var lane = 0

    static func visibleArea(window: CGRect, scroll: CGRect, pinnedBottom: CGFloat,
                            tabBar: CGRect?) -> CGRect? {
        let bounds = window.intersection(scroll)
        guard !bounds.isEmpty, !bounds.isInfinite else { return nil }
        let top = max(pinnedBottom, bounds.minY)
        var bottom = bounds.maxY
        if let tabBar, tabBar.intersects(bounds), tabBar.minY > window.midY {
            bottom = min(bottom, tabBar.minY)
        }
        guard bottom - top > 44 else { return nil }
        return CGRect(x: bounds.minX, y: top, width: bounds.width, height: bottom - top)
    }

    mutating func next(in area: CGRect, target: CGRect?, passedTarget: Bool) -> Step {
        let columns: [CGFloat] = [0.26, 0.61, 0.39]
        let offset: CGFloat
        if let target, !target.isEmpty {
            offset = target.midY - area.midY
            if let previous = lastOffset {
                if previous * offset < 0 {
                    limit = max(0.20, limit / 2)
                } else if abs(offset) >= abs(previous) - 2 {
                    lane += 1
                }
            }
            lastOffset = offset
        } else {
            // A SwiftUI List may not have materialized the row. Move past
            // horizontal controls on alternating lanes and keep page overlap.
            lane += 1
            lastOffset = nil
            offset = passedTarget ? -area.height * 0.34 : area.height
        }
        let x = area.minX + area.width * columns[lane % columns.count]
        // Even a second reversal in a short landscape window must drag, not tap.
        let distance = max(24, min(limit * area.height, abs(offset) + 10))
        let half = (offset < 0 ? -distance : distance) / 2
        return Step(start: CGPoint(x: x, y: area.midY + half),
                    end: CGPoint(x: x, y: area.midY - half),
                    fast: distance > area.height * 0.55)
    }
}
