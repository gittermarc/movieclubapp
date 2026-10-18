internal import SwiftUI

/// The same two child slots survive every width and text-size change.
struct ClubHomeAdaptivePair<Leading: View, Trailing: View>: View {
    let leadingMinimumWidth: CGFloat
    let trailingMinimumWidth: CGFloat
    let spacing: CGFloat
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    private let leading: Leading
    private let trailing: Trailing

    init(leadingMinimumWidth: CGFloat, trailingMinimumWidth: CGFloat, spacing: CGFloat,
         @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leadingMinimumWidth = leadingMinimumWidth
        self.trailingMinimumWidth = trailingMinimumWidth
        self.spacing = spacing
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        ClubHomeColumnsLayout(leadingMinimumWidth: leadingMinimumWidth,
            trailingMinimumWidth: trailingMinimumWidth, spacing: spacing,
            forceVertical: dynamicTypeSize.isAccessibilitySize, direction: layoutDirection) {
            VStack(alignment: .leading, spacing: 0) { leading }
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) { trailing }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ClubHomeColumnsLayout: Layout {
    let leadingMinimumWidth: CGFloat
    let trailingMinimumWidth: CGFloat
    let spacing: CGFloat
    let forceVertical: Bool
    let direction: LayoutDirection

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? max(1, $0) : nil }
            ?? ClubHomeLayoutPolicy.maximumReadableWidth
        return arrangement(width: width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = arrangement(width: bounds.width, subviews: subviews)
        for index in subviews.indices {
            guard index < plan.frames.count else { return }
            let frame = plan.frames[index]
            let x = direction == .rightToLeft ? bounds.width - frame.maxX : frame.minX
            subviews[index].place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + frame.minY),
                anchor: .topLeading, proposal: .init(width: frame.width, height: nil))
        }
    }

    private func arrangement(width: CGFloat, subviews: Subviews) -> Arrangement {
        guard subviews.count == 2 else { return Arrangement(size: .zero, frames: []) }
        let full = subviews.map { $0.sizeThatFits(.init(width: width, height: nil)) }
        // An absent optional child consumes neither a column nor a vertical gap.
        if full.contains(where: { $0.height <= 0.5 }) {
            return Arrangement(size: CGSize(width: width, height: full.map(\.height).max() ?? 0),
                frames: full.map { CGRect(origin: .zero, size: CGSize(width: width, height: $0.height)) })
        }
        if let columns = ClubHomeLayoutPolicy.columns(availableWidth: width,
            leadingMinimumWidth: leadingMinimumWidth, trailingMinimumWidth: trailingMinimumWidth,
            spacing: spacing, usesAccessibilityText: forceVertical) {
            let left = subviews[0].sizeThatFits(.init(width: columns.leading, height: nil))
            let right = subviews[1].sizeThatFits(.init(width: columns.trailing, height: nil))
            return Arrangement(size: CGSize(width: width, height: max(left.height, right.height)), frames: [
                CGRect(x: 0, y: 0, width: columns.leading, height: left.height),
                CGRect(x: columns.leading + spacing, y: 0, width: columns.trailing, height: right.height)
            ])
        }
        return Arrangement(size: CGSize(width: width, height: full[0].height + spacing + full[1].height), frames: [
            CGRect(x: 0, y: 0, width: width, height: full[0].height),
            CGRect(x: 0, y: full[0].height + spacing, width: width, height: full[1].height)
        ])
    }

    private struct Arrangement {
        let size: CGSize
        let frames: [CGRect]
    }
}
