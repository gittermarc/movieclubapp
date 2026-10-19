internal import SwiftUI

/// One or two columns without a fixed card width or height. Child slots stay stable.
struct StatsMetricGrid: Layout {
    let minimumColumnWidth: CGFloat
    let spacing: CGFloat
    let forceSingleColumn: Bool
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
        let available = width.flatMap { $0.isFinite ? max(1, $0) : nil } ?? max(1, minimumColumnWidth)
        let columns = !forceSingleColumn && available >= minimumColumnWidth * 2 + gap ? 2 : 1
        let columnWidth = max(1, (available - CGFloat(columns - 1) * gap) / CGFloat(columns))
        var frames: [CGRect] = []
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for index in subviews.indices {
            let column = index % columns
            if column == 0, index > 0 {
                y += rowHeight + gap
                rowHeight = 0
            }
            let size = subviews[index].sizeThatFits(.init(width: columnWidth, height: nil))
            frames.append(CGRect(x: CGFloat(column) * (columnWidth + gap), y: y,
                width: columnWidth, height: size.height))
            rowHeight = max(rowHeight, size.height)
        }
        return Plan(size: CGSize(width: available, height: y + rowHeight), frames: frames)
    }

    private struct Plan {
        let size: CGSize
        let frames: [CGRect]
    }
}
