internal import SwiftUI

/// One poster consumer survives density, contrast, corner and surface changes.
struct ContentLibraryRow: View {
    let movie: Movie
    let status: ContentOwnRatingStatus
    let compact: Bool
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    @ContentLibraryTheme private var theme

    var body: some View {
        let colors = theme
        let style: MovieViewStyle = compact ? .compactList : .cards
        let spacing = compact ? colors.metrics.compactRowHStackSpacing : colors.metrics.rowHStackSpacing
        let layout = size.isAccessibilitySize && colors.palette != nil
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: colors.metrics.cardVerticalSpacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        layout {
            if !compact || display.showPosterInCompactList {
                ContentLibraryPoster(path: movie.posterPath,
                    size: compact ? CGSize(width: 34, height: 50) : CGSize(width: 50, height: 75),
                    style: style, theme: colors)
            }
            ContentMovieCaption(movie: movie, status: status, style: style, theme: colors)
        }
        .modifier(ContentMovieSurface(movieID: movie.id, style: style, theme: colors))
    }
}
