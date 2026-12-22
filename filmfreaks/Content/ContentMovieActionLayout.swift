internal import SwiftUI

/// Measure the existing two controls once per layout pass. Neither path duplicates a link
/// or an image consumer. The rating action can wrap without taking the poster's space.
struct ContentMovieActionLayout: Layout {
    let minimumFilmWidth: CGFloat
    let maximumActionWidth: CGFloat
    let spacing: CGFloat
    let layoutDirection: LayoutDirection

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        frames(width: proposal.width, subviews: subviews).reduce(CGRect.zero) { $0.union($1) }.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let positions = frames(width: bounds.width, subviews: subviews)
        for (item, rect) in zip(subviews, positions) {
            let x = layoutDirection == .rightToLeft ? bounds.maxX - rect.maxX : bounds.minX + rect.minX
            item.place(at: CGPoint(x: x, y: bounds.minY + rect.minY),
                       anchor: .topLeading, proposal: ProposedViewSize(width: rect.width, height: rect.height))
        }
    }

    private func frames(width proposal: CGFloat?, subviews: Subviews) -> [CGRect] {
        guard subviews.count == 2 else { return [] }
        let natural = subviews[1].sizeThatFits(.unspecified)
        let actionWidth = min(maximumActionWidth, max(44, natural.width))
        let required = minimumFilmWidth + spacing + actionWidth
        let width = proposal.flatMap { $0.isFinite ? max(1, $0) : nil } ?? required
        let beside = width >= required
        let filmWidth = beside ? width - actionWidth - spacing : width
        let film = subviews[0].sizeThatFits(ProposedViewSize(width: filmWidth, height: nil))
        let action = subviews[1].sizeThatFits(ProposedViewSize(width: beside ? actionWidth : width, height: nil))
        if beside {
            let height = max(film.height, action.height)
            return [
                CGRect(x: 0, y: (height - film.height) / 2, width: filmWidth, height: film.height),
                CGRect(x: filmWidth + spacing, y: (height - action.height) / 2,
                       width: actionWidth, height: action.height)
            ]
        }
        return [
            CGRect(x: 0, y: 0, width: width, height: film.height),
            CGRect(x: 0, y: film.height + spacing / 2, width: min(width, action.width), height: action.height)
        ]
    }
}
