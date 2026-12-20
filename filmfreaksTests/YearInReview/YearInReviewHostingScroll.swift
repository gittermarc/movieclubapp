#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import filmfreaks

/// A measured offscreen frame alone is insufficient. Move only the actual
/// outer scroll view. Wait for fresh geometry from the SwiftUI field.
@MainActor
struct YearInReviewHostingScroll {
    enum Edge { case top, bottom, whole }

    let root: UIView
    let scroll: UIScrollView
    let viewport: CGRect

    func reveal(_ part: YearInReviewLayoutPart, edge: Edge,
                frames: YearInReviewHostingFrames, label: String) async throws {
        let old = try #require(frames.latest[part])
        guard !visible(old, edge: edge) else { return }
        let from = scroll.contentOffset
        let minimum = -scroll.adjustedContentInset.top
        let maximum = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height
        try #require(scroll.isScrollEnabled && maximum > minimum, "\(label) · \(part) nicht scrollbar")
        let delta: CGFloat
        if edge == .bottom {
            delta = old.maxY - viewport.maxY
        } else {
            delta = old.minY - viewport.minY
        }
        let target = min(maximum, max(minimum, from.y + delta))
        scroll.setContentOffset(CGPoint(x: from.x, y: target), animated: false)
        try await dataSafetyEventually("\(label) · \(part) · \(edge) nach dem Scrollen") {
            root.setNeedsLayout()
            root.layoutIfNeeded()
            guard let updated = frames.latest[part], updated != old,
                  abs(scroll.contentOffset.y - from.y) > 0.5 else { return false }
            return visible(updated, edge: edge)
        }
        #expect(abs(scroll.contentOffset.x - from.x) <= 0.5, "\(label) · horizontale Verschiebung")
    }

    private func visible(_ rect: CGRect, edge: Edge) -> Bool {
        guard !rect.isEmpty, rect.minX >= viewport.minX - 1, rect.maxX <= viewport.maxX + 1 else { return false }
        let top = rect.minY >= viewport.minY - 1 && rect.minY <= viewport.maxY + 1
        let bottom = rect.maxY <= viewport.maxY + 1 && rect.maxY >= viewport.minY - 1
        switch edge {
        case .top: return top
        case .bottom: return bottom
        case .whole: return top && bottom
        }
    }
}
#endif
