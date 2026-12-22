internal import SwiftUI

/// Only the movie link owns a card. List backgrounds, reasons and rating actions stay outside it.
struct ContentMovieSurface: ViewModifier {
    let movieID: UUID
    let style: MovieViewStyle
    let theme: ContentLibraryStyle

    func body(content: Content) -> some View {
        let card = theme.usesCard(style)
        let selected = theme.isSelected(movieID)
        let shape = RoundedRectangle(cornerRadius: theme.radius, style: .continuous)
        let legacyShadow = card && theme.palette == nil
        let compact = style == .compactList
        content
            .padding(.horizontal, card && style != .posterGrid ? theme.metrics.rowPadding : 0)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background {
                if card {
                    shape.fill(theme.palette?.card ?? Color(.secondarySystemBackground))
                        .shadow(color: legacyShadow ? .black.opacity(compact ? 0.04 : 0.05) : .clear,
                                radius: compact ? 3 : 4, y: compact ? 1 : 2)
                }
            }
            .overlay {
                if let edge = theme.edge(for: movieID) {
                    shape.strokeBorder(edge, lineWidth: selected ? 3 : (theme.highContrast ? 2 : 1))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
            .padding(.vertical, card && style != .posterGrid ? theme.metrics.cardVerticalSpacing : 0)
    }

    private var verticalPadding: CGFloat {
        switch style {
        case .posterGrid: return 0
        case .compactList: return theme.metrics.compactRowVerticalPadding
        case .cards: return theme.cards || theme.palette != nil ? theme.metrics.rowPadding : 8
        }
    }
}
