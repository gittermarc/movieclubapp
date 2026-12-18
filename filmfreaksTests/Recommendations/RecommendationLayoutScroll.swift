#if DEBUG && targetEnvironment(simulator)
import UIKit

/// A measured rectangle can already exist below the visible section of a
/// ScrollView. Never move a frame or enlarge its bounds to make a check pass.
@MainActor
enum RecommendationLayoutScroll {
    case initial
    case automaticTarget
    case lastSection

    func isReady(in root: UIView, viewport: CGRect?, measured: [CGRect], expected: Int) -> Bool {
        guard self != .initial else { return true }
        guard let viewport, !viewport.isEmpty else { return false }
        let complete = measured.count == expected && measured.allSatisfy { !$0.isEmpty }
        let below = measured.contains { $0.maxY > viewport.maxY + 0.5 }
        if complete && !below {
            return measured.allSatisfy { $0.minY >= viewport.minY - 0.5 }
        }

        // The search detail owns its own jump. A missed jump must fail there.
        // In the other two hosts the tested controls are in the last section.
        // A List may not have materialized that section yet.
        if self == .lastSection, let scroll = verticalContainer(in: root) {
            let end = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height
            if end > scroll.contentOffset.y + 0.5 {
                scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: end), animated: false)
            }
        }
        // Only a subsequent SwiftUI geometry report can establish success.
        return false
    }

    /// The outer vertical page owns the content. Leave horizontal carousels alone.
    private func verticalContainer(in view: UIView) -> UIScrollView? {
        guard !view.isHidden else { return nil }
        if let scroll = view as? UIScrollView, scroll.isScrollEnabled, scroll.bounds.height > 0 {
            let inset = scroll.adjustedContentInset
            if scroll.contentSize.height + inset.top + inset.bottom > scroll.bounds.height + 0.5 {
                return scroll
            }
        }
        for child in view.subviews {
            if let found = verticalContainer(in: child) { return found }
        }
        return nil
    }
}
#endif
