internal import SwiftUI

/// One flexible text column with optional leading and trailing content.
/// The same avatars and buttons stay mounted when the container changes size.
struct GroupSettingsAdaptiveRow<Content: View>: View {
    let minimumTextWidth: CGFloat
    let textIndex: Int
    private let content: Content
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    init(minimumTextWidth: CGFloat, textIndex: Int, @ViewBuilder content: () -> Content) {
        self.minimumTextWidth = minimumTextWidth
        self.textIndex = textIndex
        self.content = content()
    }

    var body: some View {
        GroupSettingsRowLayout(
            minimumTextWidth: minimumTextWidth * scale,
            textIndex: textIndex,
            spacing: displaySettings.metrics.rowHStackSpacing,
            forceVertical: textSize.isAccessibilitySize
        ) { content }
    }
}

private struct GroupSettingsRowLayout: Layout {
    let minimumTextWidth: CGFloat
    let textIndex: Int
    let spacing: CGFloat
    let forceVertical: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrangement(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = arrangement(width: bounds.width, subviews: subviews)
        for (child, frame) in zip(subviews, plan.frames) {
            child.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                anchor: .topLeading, proposal: ProposedViewSize(width: frame.width, height: nil))
        }
    }

    private func arrangement(width proposed: CGFloat?, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        guard subviews.indices.contains(textIndex) else { return (.zero, []) }
        let offered: CGFloat? = proposed.flatMap { $0.isFinite ? $0 : nil }
        var columns = Array(repeating: CGFloat.zero, count: subviews.count)
        var reserved = spacing * CGFloat(subviews.count - 1)
        if !forceVertical {
            for index in subviews.indices where index != textIndex {
                columns[index] = subviews[index].sizeThatFits(.unspecified).width
                reserved += columns[index]
            }
        }
        let width = max(1, offered ?? (reserved + minimumTextWidth))
        let inline = !forceVertical && width >= reserved + minimumTextWidth
        columns[textIndex] = width - reserved
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var height: CGFloat = 0
        for index in subviews.indices {
            let column = inline ? columns[index] : width
            let size = subviews[index].sizeThatFits(.init(width: column, height: nil))
            let y = inline || index == 0 ? 0 : height + spacing
            frames.append(CGRect(x: x, y: y, width: column, height: size.height))
            if inline { x += column + spacing }
            height = max(height, y + size.height)
        }
        return (CGSize(width: width, height: height), frames)
    }
}
