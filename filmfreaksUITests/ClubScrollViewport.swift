import CoreGraphics
import XCTest

/// Geometry for the Club, its draft list and the two scrollable forms.
/// A presented editor owns its own navigation and footer.
struct ClubScrollViewport {
    enum Owner: String {
        case home, drafts, editor, completion
    }

    @MainActor
    static func owner(in app: XCUIApplication, dashboard: XCUIElement?) -> Owner? {
        if app.buttons["rating.editor.close"].exists { return .editor }
        if app.scrollViews["movieNight.completion.form"].exists { return .completion }
        if app.scrollViews["shell.club.drafts.list"].exists { return .drafts }
        return dashboard == nil ? nil : .home
    }

    static func area(window: CGRect, scroll: CGRect, top: CGFloat, tabs: CGRect?,
                     keyboard: CGRect?, footer: CGRect?) -> CGRect? {
        guard let visible = ShellViewportGesture.visibleArea(
            window: window, scroll: scroll, pinnedBottom: top, tabBar: tabs
        ) else { return nil }
        var bottom = visible.maxY
        for case let boundary? in [keyboard, footer] where boundary.intersects(visible) {
            bottom = min(bottom, boundary.minY)
        }
        let height = bottom - visible.minY
        guard height > 44, visible.width > 44 else { return nil }
        return CGRect(origin: visible.origin, size: CGSize(width: visible.width, height: height))
    }

    // MovieRatingSaveBar places its draft status above progress and actions.
    // The full-width bar also consumes ten points above its first row.
    static func editorFooter(status: CGRect?, progress: CGRect?, save: CGRect?) -> CGRect? {
        let first = [status, progress, save].compactMap { $0 }
            .filter { !$0.isEmpty && !$0.isInfinite }
            .min { $0.minY < $1.minY }
        return first?.insetBy(dx: 0, dy: -10)
    }

    // At accessibility sizes the comment's center can be behind the save bar
    // even when a usable part of the TextView is on screen. XCTest still has
    // to confirm an actual hit on that field.
    static func exposedEditorComment(_ field: CGRect, in area: CGRect) -> CGRect? {
        guard !field.isInfinite, field.height > area.height else { return nil }
        let visible = field.intersection(area)
        guard !visible.isEmpty, visible.width >= 44, visible.height >= 44 else { return nil }
        return visible
    }

    private var gesture = ShellViewportGesture()
    private var lastMoveForward: Bool?
    private var returning = false
    private var previousY: CGFloat?
    private var lane = 0
    private var useListInterior = false

    mutating func next(in area: CGRect, target: CGRect, owner: Owner = .home) -> ShellViewportGesture.Step {
        let isClubList = owner == .home || owner == .drafts
        // Both long lists jumped back several pages during edge drags.
        // After such a reversal stay on an interior lane for this search.
        if isClubList, !target.isEmpty, let previousY, let lastMoveForward {
            let progress = lastMoveForward ? previousY - target.midY : target.midY - previousY
            if progress < -area.height { useListInterior = true }
        }
        // A lazy target can leave the hierarchy after being passed. Go back
        // towards its last measured position instead of blindly paging on.
        if target.isEmpty {
            if let lastMoveForward { returning = lastMoveForward }
            lastMoveForward = nil
        } else {
            lastMoveForward = target.midY >= area.midY
            returning = false
        }
        let step = gesture.next(in: area, target: target, passedTarget: returning)
        // Vary the drag origin when a gesture stalls.
        if let previousY, abs(previousY - target.midY) < 2 { lane += 1 }
        else { lane = 0 }
        previousY = target.midY
        if owner == .editor {
            // Both large-text runs stalled at the same row on all three
            // leading lanes. The shorter trailing drag cleared that row.
            // Use the outer padding only after a stall. Stay on the left
            // once the field approaches the viewport to avoid its indicator.
            let farBelow = !target.isEmpty && target.minY > area.maxY + 44
            let escapeX = farBelow ? area.maxX - 12 : area.minX + 12
            let options: [(x: CGFloat, fraction: CGFloat)] = [
                (area.minX + 22, 0.72), (area.minX + 21, 0.52),
                (area.minX + 23, 0.36), (escapeX, 0.52)
            ]
            let drag = options[lane % options.count]
            let travel = min(abs(step.start.y - step.end.y), max(24, area.height * drag.fraction))
            let half = step.start.y > step.end.y ? travel / 2 : -travel / 2
            return ShellViewportGesture.Step(start: CGPoint(x: drag.x, y: area.midY + half),
                                             end: CGPoint(x: drag.x, y: area.midY - half), fast: false)
        }
        let margins: [CGFloat] = [12, 8, 14]
        var x = area.maxX - margins[lane % margins.count]
        if isClubList {
            let space = area.maxX - target.maxX
            if useListInterior || (owner == .drafts && (target.isEmpty || space < 44)) {
                x = step.start.x
            } else if !target.isEmpty, space >= 44 {
                // Use the available space beside the button, keeping clear
                // of the trailing scroll indicator even on the first drag.
                x = lane == 0 ? area.maxX - min(44, space * 0.75) : step.start.x
            }
        }
        // A measured list target may be dozens of viewports away.
        // Allow momentum only on the long approach, then resume precision drags.
        let fast = isClubList && !target.isEmpty && abs(target.midY - area.midY) > 4 * area.height
        return ShellViewportGesture.Step(start: CGPoint(x: x, y: step.start.y),
                                         end: CGPoint(x: x, y: step.end.y), fast: fast)
    }
}
