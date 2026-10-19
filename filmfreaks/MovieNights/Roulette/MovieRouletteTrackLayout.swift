internal import SwiftUI

/// The existing strip metrics place the cards; measured content determines height.
struct MovieRouletteTrackLayout: Layout {
    var position: CGFloat
    var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }
    private let verticalInset: CGFloat = 30

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? max(1, $0) : nil } ?? 320
        let metrics = MovieRouletteSpinStripLayout.metrics(for: CGSize(width: width, height: 0))
        let height = subviews.map { $0.sizeThatFits(.init(width: metrics.totalCardWidth, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height + verticalInset * 2)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let metrics = MovieRouletteSpinStripLayout.metrics(for: bounds.size)
        let firstX = bounds.minX + metrics.horizontalInset + metrics.centeredOffset - position * metrics.step
        for index in subviews.indices {
            subviews[index].place(at: CGPoint(x: firstX + CGFloat(index) * metrics.step,
                y: bounds.minY + verticalInset), anchor: .topLeading,
                proposal: .init(width: metrics.totalCardWidth, height: nil))
        }
    }
}
