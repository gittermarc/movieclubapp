internal import SwiftUI

struct MovieRatingCompactHeaderView: View {
    let movie: Movie
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            MovieRatingPosterThumbnailView(movie: movie, width: 42, height: 62,
                cornerRadius: theme.palette == nil ? 8 : appearance?.settings.posterCornerRadius ?? 8)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rating.flow.movieTitle")
                Text(movie.year)
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
