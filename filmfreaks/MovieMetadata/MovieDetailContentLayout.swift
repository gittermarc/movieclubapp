internal import SwiftUI

/// Shared readable content width for collection and search details, including
/// resizable windows. It deliberately does not replace their navigation.
struct MovieDetailReadableContent<Content: View>: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing + 4) {
            content
        }
        .padding(displaySettings.metrics.rowHStackSpacing + 4)
        .foregroundStyle(theme.palette.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
        .fontDesign(displaySettings.preferredFontDesign)
        .frame(maxWidth: 1_040, alignment: .leading)
        .frame(maxWidth: .infinity)
    }
}

struct MovieDetailAdaptiveColumns<Leading: View, Trailing: View>: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let leading: Leading
    private let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        MovieDetailColumnsLayout(
            spacing: displaySettings.metrics.rowHStackSpacing + 4,
            forceVertical: dynamicTypeSize.isAccessibilitySize
        ) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing + 4) {
                leading
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing + 4) {
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct MovieDetailColumnsLayout: Layout {
    let spacing: CGFloat
    let forceVertical: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let proposedWidth = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let width = max(proposedWidth ?? 600, 1)
        let fullWidthSizes = subviews.map { $0.sizeThatFits(.init(width: width, height: nil)) }
        if fullWidthSizes[0].height <= 0.5 || fullWidthSizes[1].height <= 0.5 {
            return CGSize(width: width, height: max(fullWidthSizes[0].height, fullWidthSizes[1].height))
        }
        let horizontal = !forceVertical && width >= 760
        let columnWidth = horizontal ? (width - spacing) / 2 : width
        let sizes = subviews.map { $0.sizeThatFits(.init(width: columnWidth, height: nil)) }
        return CGSize(
            width: width,
            height: horizontal ? max(sizes[0].height, sizes[1].height) : sizes[0].height + spacing + sizes[1].height
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let fullWidthProposal = ProposedViewSize(width: bounds.width, height: nil)
        let fullWidthSizes = subviews.map { $0.sizeThatFits(fullWidthProposal) }
        if fullWidthSizes[0].height <= 0.5 || fullWidthSizes[1].height <= 0.5 {
            for index in subviews.indices {
                subviews[index].place(at: bounds.origin, anchor: .topLeading, proposal: fullWidthProposal)
            }
            return
        }
        let horizontal = !forceVertical && bounds.width >= 760
        let columnWidth = horizontal ? (bounds.width - spacing) / 2 : bounds.width
        let columnProposal = ProposedViewSize(width: columnWidth, height: nil)
        subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: columnProposal)
        let leadingHeight = subviews[0].sizeThatFits(columnProposal).height
        subviews[1].place(
            at: CGPoint(
                x: bounds.minX + (horizontal ? columnWidth + spacing : 0),
                y: bounds.minY + (horizontal ? 0 : leadingHeight + spacing)
            ),
            anchor: .topLeading,
            proposal: columnProposal
        )
    }
}
