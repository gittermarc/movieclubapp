internal import SwiftUI

/// Measures the same group/member/activity controls; reflow never duplicates
/// avatar consumers or swaps the controls into another ViewThatFits tree.
struct ContentContextLayout: Layout {
    var groupMinimum: CGFloat
    var memberMinimum: CGFloat
    var spacing: CGFloat
    var usesAccessibilityText: Bool
    var layoutDirection: LayoutDirection = .leftToRight

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        plan(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = plan(width: bounds.width, subviews: subviews)
        for index in subviews.indices {
            guard index < result.frames.count else { continue }
            let frame = result.frames[index]
            subviews[index].place(
                at: CGPoint(x: layoutDirection == .rightToLeft ? bounds.maxX - frame.maxX : bounds.minX + frame.minX,
                            y: bounds.minY + frame.minY),
                anchor: .topLeading, proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func plan(width proposedWidth: CGFloat?, subviews: Subviews) -> Plan {
        guard subviews.count == 2 || subviews.count == 3 else { return Plan(size: .zero, frames: []) }
        let gap = spacing.isFinite ? max(0, spacing) : 0
        let naturalSizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let hasActivity = subviews.count == 3 && (naturalSizes[2].width > 0 || naturalSizes[2].height > 0)
        let activeCount = hasActivity ? 3 : 2
        let ideal = naturalSizes.prefix(activeCount).reduce(CGFloat.zero) { $0 + $1.width }
            + gap * CGFloat(activeCount - 1)
        let rawWidth = proposedWidth ?? ideal
        let width = rawWidth.isFinite ? max(1, rawWidth) : max(1, groupMinimum + memberMinimum)
        let activityWidth = hasActivity ? min(width, max(44, naturalSizes[2].width)) : 0
        let arrangement = ContentContextLayoutPolicy.arrangement(
            width: width, groupMinimum: groupMinimum, memberMinimum: memberMinimum,
            activityWidth: hasActivity ? activityWidth : nil, spacing: gap,
            usesAccessibilityText: usesAccessibilityText
        )
        var widths = Array(repeating: width, count: subviews.count)
        if subviews.count == 3 { widths[2] = activityWidth }
        switch arrangement {
        case .inline:
            let available = width - activityWidth - gap * CGFloat(activeCount - 1)
            let extra = max(0, available - groupMinimum - memberMinimum)
            widths[0] = groupMinimum + extra * 0.55
            widths[1] = max(1, available - widths[0])
        case .twoRows:
            widths[1] = hasActivity ? max(1, width - activityWidth - gap) : width
        case .vertical:
            break
        }
        let sizes = subviews.indices.map {
            subviews[$0].sizeThatFits(ProposedViewSize(width: widths[$0], height: nil))
        }
        var frames = sizes.indices.map { CGRect(origin: .zero, size: CGSize(width: widths[$0], height: sizes[$0].height)) }
        let height: CGFloat
        switch arrangement {
        case .inline:
            height = sizes.prefix(activeCount).map(\.height).max() ?? 0
            var x: CGFloat = 0
            for index in 0..<activeCount {
                frames[index].origin = CGPoint(x: x, y: (height - sizes[index].height) / 2)
                x += widths[index] + gap
            }
        case .twoRows:
            let rowHeight = max(sizes[1].height, hasActivity ? sizes[2].height : 0)
            frames[1].origin.y = sizes[0].height + gap + (rowHeight - sizes[1].height) / 2
            if hasActivity {
                frames[2].origin = CGPoint(x: width - activityWidth,
                                          y: sizes[0].height + gap + (rowHeight - sizes[2].height) / 2)
            }
            height = sizes[0].height + gap + rowHeight
        case .vertical:
            var y: CGFloat = 0
            for index in 0..<activeCount {
                frames[index].origin.y = y
                y += sizes[index].height + gap
            }
            height = max(0, y - gap)
        }
        return Plan(size: CGSize(width: width, height: height), frames: frames)
    }

    private struct Plan {
        var size: CGSize
        var frames: [CGRect]
    }
}
