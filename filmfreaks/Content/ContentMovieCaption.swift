internal import SwiftUI

/// The link presents facts, own contribution and numeric source in that order.
struct ContentMovieCaption: View {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size

    let movie: Movie
    let status: ContentOwnRatingStatus
    let style: MovieViewStyle
    let theme: ContentLibraryStyle

    var body: some View {
        let facts = ContentMovieMetadata(movie: movie, display: display, style: style)
        VStack(alignment: .leading, spacing: spacing) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(movie.title)
                    .font(titleFont)
                    .foregroundStyle(theme.text)
                    .lineLimit(theme.palette == nil && !size.isAccessibilitySize ? 2 : nil)
                    .fixedSize(horizontal: false, vertical: true)
                if theme.isSelected(movie.id) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(theme.palette?.accent ?? .primary)
                        .accessibilityHidden(true)
                }
            }
            if let line = facts.line {
                Text(verbatim: line)
                    .font(style == .cards ? .subheadline : .caption2)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let suggestion = facts.suggestion {
                Text(verbatim: suggestion)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ContentOwnRatingStatusView(status: status, movieId: movie.id, surfacePalette: theme.palette)
            ContentRatingValueView(movie: movie, compact: style != .cards)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var titleFont: Font {
        switch style {
        case .cards: return .headline
        case .compactList: return .subheadline.weight(.semibold)
        case .posterGrid: return .caption.weight(.semibold)
        }
    }

    private var spacing: CGFloat {
        switch style {
        case .cards: return theme.palette == nil ? 2 : theme.metrics.cardInnerSpacing / 2
        case .compactList: return 3
        case .posterGrid: return 5
        }
    }
}
