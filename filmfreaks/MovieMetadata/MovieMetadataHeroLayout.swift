internal import SwiftUI

/// Proposes the full remaining text width and returns its actual height. There is
/// no maximum title height, including when Dynamic Type requires a vertical hero.
struct MovieMetadataHeroLayout: Layout {
    var spacing: CGFloat
    var forceVertical: Bool
    private let preferredPosterWidth: CGFloat = 104
    private let minimumTextWidth: CGFloat = 180

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let proposedWidth = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let width = max(proposedWidth ?? 600, 1)
        let posterWidth = min(preferredPosterWidth, width)
        let horizontal = usesHorizontalLayout(width: width)
        let textWidth = horizontal ? width - posterWidth - spacing : width
        let textSize = subviews[1].sizeThatFits(.init(width: textWidth, height: nil))
        let posterHeight = posterWidth * 1.5
        return CGSize(
            width: width,
            height: horizontal ? max(posterHeight, textSize.height) : posterHeight + spacing + textSize.height
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let posterWidth = min(preferredPosterWidth, bounds.width)
        let posterHeight = posterWidth * 1.5
        let horizontal = usesHorizontalLayout(width: bounds.width)
        subviews[0].place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: .init(width: posterWidth, height: posterHeight)
        )
        let textOrigin = CGPoint(
            x: bounds.minX + (horizontal ? posterWidth + spacing : 0),
            y: bounds.minY + (horizontal ? 0 : posterHeight + spacing)
        )
        subviews[1].place(
            at: textOrigin,
            anchor: .topLeading,
            proposal: .init(width: horizontal ? bounds.width - posterWidth - spacing : bounds.width, height: nil)
        )
    }

    private func usesHorizontalLayout(width: CGFloat) -> Bool {
        !forceVertical && width >= preferredPosterWidth + spacing + minimumTextWidth
    }
}
