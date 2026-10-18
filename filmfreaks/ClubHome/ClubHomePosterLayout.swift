internal import SwiftUI

/// A presentation-only layout. It always gives the text its natural height.
struct ClubHomePosterLayout: Layout {
    var posterWidth: CGFloat
    var minimumTextWidth: CGFloat
    var spacing: CGFloat
    var forceVertical: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let width = max(1, proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 600)
        let poster = min(posterWidth, width)
        let isHorizontal = horizontal(width)
        let text = subviews[1].sizeThatFits(.init(width: isHorizontal ? width - poster - spacing : width, height: nil))
        return CGSize(width: width,
            height: isHorizontal ? max(poster * 1.5, text.height) : poster * 1.5 + spacing + text.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let poster = min(posterWidth, bounds.width)
        let isHorizontal = horizontal(bounds.width)
        subviews[0].place(at: bounds.origin, anchor: .topLeading,
                         proposal: .init(width: poster, height: poster * 1.5))
        subviews[1].place(
            at: CGPoint(x: bounds.minX + (isHorizontal ? poster + spacing : 0),
                        y: bounds.minY + (isHorizontal ? 0 : poster * 1.5 + spacing)),
            anchor: .topLeading,
            proposal: .init(width: isHorizontal ? bounds.width - poster - spacing : bounds.width, height: nil)
        )
    }

    private func horizontal(_ width: CGFloat) -> Bool {
        !forceVertical && width >= posterWidth + spacing + minimumTextWidth
    }
}
