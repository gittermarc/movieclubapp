import CoreGraphics

/// Geometry for the first local search card. The results toolbar scrolls with
/// the cards, while the search field and the scanner stay above the list.
struct SearchResultViewport {
    private var gesture = ShellViewportGesture()
    private var lastMoveWithTargetWasForward: Bool?
    private var returning = false

    static func area(window: CGRect, scroll: CGRect, pinnedBottom: CGFloat,
                     tabBar: CGRect?, keyboard: CGRect?) -> CGRect? {
        guard let visible = ShellViewportGesture.visibleArea(
            window: window, scroll: scroll, pinnedBottom: pinnedBottom, tabBar: tabBar
        ) else { return nil }
        guard let keyboard, !keyboard.isEmpty, keyboard.intersects(visible) else { return visible }
        let height = keyboard.minY - visible.minY
        guard height > 44 else { return nil }
        return CGRect(origin: visible.origin, size: CGSize(width: visible.width, height: height))
    }

    static func canHit(_ frame: CGRect, in area: CGRect) -> Bool {
        guard !frame.isEmpty, area.contains(CGPoint(x: frame.midX, y: frame.midY)) else {
            return false
        }
        // The entire details button can be taller than the viewport.
        return frame.intersection(area).height >= min(44, frame.height)
    }

    mutating func next(in area: CGRect, target: CGRect?, toolbar: CGRect?,
                       successor: CGRect?) -> ShellViewportGesture.Step {
        if let target, !target.isEmpty {
            lastMoveWithTargetWasForward = target.midY >= area.midY
            returning = false
            return gesture.next(in: area, target: target, passedTarget: false)
        }

        // A lazy row may disappear between measurements. Reverse the last
        // measured move once, then keep that direction until we get evidence.
        if let toolbar, !toolbar.isEmpty, toolbar.intersects(area) {
            returning = false
        } else if let successor, !successor.isEmpty, successor.minY < area.maxY {
            returning = true
        } else if let forward = lastMoveWithTargetWasForward {
            returning = forward
        }
        lastMoveWithTargetWasForward = nil
        return gesture.next(in: area, target: nil, passedTarget: returning)
    }
}
