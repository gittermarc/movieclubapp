internal import SwiftUI

/// Fits the offered content width and measures each item's natural wrapped height.
struct MovieNightWrappingLayout: Layout {
    var spacing: CGFloat
    var direction: LayoutDirection = .leftToRight

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrangement(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = arrangement(width: bounds.width, subviews: subviews)
        for index in subviews.indices {
            let frame = plan.frames[index]
            let x = direction == .rightToLeft ? bounds.maxX - frame.maxX : bounds.minX + frame.minX
            subviews[index].place(at: CGPoint(x: x, y: bounds.minY + frame.minY), anchor: .topLeading,
                proposal: .init(width: frame.width, height: nil))
        }
    }

    private func arrangement(width: CGFloat?, subviews: Subviews) -> Plan {
        let gap = max(0, spacing)
        let ideal = subviews.map { $0.sizeThatFits(.unspecified) }
        let available = width.flatMap { $0.isFinite ? max(1, $0) : nil }
            ?? max(1, ideal.map(\.width).max() ?? 1)
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for index in subviews.indices {
            let itemWidth = min(available, max(1, ideal[index].width))
            let size = subviews[index].sizeThatFits(.init(width: itemWidth, height: nil))
            if x > 0, x + itemWidth > available {
                x = 0
                y += rowHeight + gap
                rowHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: itemWidth, height: size.height))
            x += itemWidth + gap
            rowHeight = max(rowHeight, size.height)
        }
        return Plan(size: CGSize(width: available, height: y + rowHeight), frames: frames)
    }

    private struct Plan {
        let size: CGSize
        let frames: [CGRect]
    }
}
