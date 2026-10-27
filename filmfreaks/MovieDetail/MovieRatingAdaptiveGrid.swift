internal import SwiftUI

/// A small, eager grid: all seven criteria remain part of the readable content.
/// The proposal comes from the host, including a sheet or a narrow split view.
struct MovieRatingAdaptiveGrid<Content: View>: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var columnScale: CGFloat = 1

    private let minimumColumnWidth: CGFloat
    private let content: Content

    init(minimumColumnWidth: CGFloat = 160, @ViewBuilder content: () -> Content) {
        self.minimumColumnWidth = minimumColumnWidth
        self.content = content()
    }

    var body: some View {
        MovieRatingColumnsLayout(
            minimumColumnWidth: minimumColumnWidth * columnScale,
            spacing: displaySettings.metrics.cardInnerSpacing,
            forceSingleColumn: dynamicTypeSize.isAccessibilitySize
        ) {
            content
        }
    }
}

struct MovieRatingColumnsLayout: Layout {
    let minimumColumnWidth: CGFloat
    let spacing: CGFloat
    let forceSingleColumn: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = max(0, proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? minimumColumnWidth)
        let columns = columnCount(width: width, count: subviews.count)
        let columnWidth = max(0, (width - CGFloat(columns - 1) * spacing) / CGFloat(columns))
        let heights = rowHeights(subviews: subviews, columns: columns, width: columnWidth)
        return CGSize(width: width, height: heights.reduce(0, +) + CGFloat(heights.count - 1) * spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let columns = columnCount(width: bounds.width, count: subviews.count)
        let columnWidth = max(0, (bounds.width - CGFloat(columns - 1) * spacing) / CGFloat(columns))
        let heights = rowHeights(subviews: subviews, columns: columns, width: columnWidth)
        var y = bounds.minY

        for row in heights.indices {
            for column in 0..<columns {
                let index = row * columns + column
                guard index < subviews.count else { break }
                subviews[index].place(
                    at: CGPoint(x: bounds.minX + CGFloat(column) * (columnWidth + spacing), y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: columnWidth, height: nil)
                )
            }
            y += heights[row] + spacing
        }
    }

    private func columnCount(width: CGFloat, count: Int) -> Int {
        !forceSingleColumn && count > 1 && width >= 2 * minimumColumnWidth + spacing ? 2 : 1
    }

    private func rowHeights(subviews: Subviews, columns: Int, width: CGFloat) -> [CGFloat] {
        var heights: [CGFloat] = []
        for index in subviews.indices {
            let height = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil)).height
            if index % columns == 0 {
                heights.append(height)
            } else {
                heights[heights.count - 1] = max(heights[heights.count - 1], height)
            }
        }
        return heights
    }
}
