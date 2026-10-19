internal import SwiftUI

/// Repositions the same two content slots using the offered width and natural heights.
struct MovieNightAdaptiveRow: Layout {
    let primaryMinimum: CGFloat
    let spacing: CGFloat
    let forceVertical: Bool
    var direction: LayoutDirection = .leftToRight

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrangement(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = arrangement(width: bounds.width, subviews: subviews)
        for index in subviews.indices {
            guard index < plan.frames.count else { return }
            let frame = plan.frames[index]
            let x = direction == .rightToLeft ? bounds.maxX - frame.maxX : bounds.minX + frame.minX
            subviews[index].place(at: CGPoint(x: x, y: bounds.minY + frame.minY), anchor: .topLeading,
                proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }

    private func arrangement(width: CGFloat?, subviews: Subviews) -> Plan {
        guard !subviews.isEmpty else { return Plan(size: .zero, frames: []) }
        if subviews.count == 1 {
            let ideal = subviews[0].sizeThatFits(.unspecified)
            let width = width.flatMap { $0.isFinite ? max(1, $0) : nil } ?? max(1, ideal.width)
            let size = subviews[0].sizeThatFits(.init(width: width, height: nil))
            return Plan(size: CGSize(width: width, height: size.height),
                frames: [CGRect(x: 0, y: 0, width: width, height: size.height)])
        }
        guard subviews.count == 2 else { return Plan(size: .zero, frames: []) }
        let ideal = subviews.map { $0.sizeThatFits(.unspecified) }
        let gap = max(0, spacing)
        let available = width.flatMap { $0.isFinite ? max(1, $0) : nil }
            ?? max(primaryMinimum, ideal[0].width) + gap + ideal[1].width
        let secondaryWidth = min(available, ideal[1].width)
        let inline = !forceVertical && available >= primaryMinimum + gap + secondaryWidth
        let primaryWidth = inline ? available - gap - secondaryWidth : available
        let first = subviews[0].sizeThatFits(.init(width: primaryWidth, height: nil))
        let second = subviews[1].sizeThatFits(.init(width: inline ? secondaryWidth : available, height: nil))
        let height = inline ? max(first.height, second.height) : first.height + gap + second.height
        return Plan(size: CGSize(width: available, height: height), frames: [
            CGRect(x: 0, y: inline ? (height - first.height) / 2 : 0,
                   width: primaryWidth, height: first.height),
            CGRect(x: inline ? primaryWidth + gap : 0,
                   y: inline ? (height - second.height) / 2 : first.height + gap,
                   width: inline ? secondaryWidth : available, height: second.height)
        ])
    }

    private struct Plan {
        let size: CGSize
        let frames: [CGRect]
    }
}
