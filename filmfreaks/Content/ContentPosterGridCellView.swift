internal import SwiftUI

struct ContentPosterGridCellView: View {
    let movie: Movie
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable
    @ContentLibraryTheme private var theme

    var body: some View {
        let colors = theme
        let card = colors.usesCard(.posterGrid)
        let inset = card ? colors.metrics.compactRowVerticalPadding : (colors.palette == nil ? 0 : 4)
        VStack(alignment: .leading, spacing: 5) {
            // Reserve the entire adaptive width before measuring the image target.
            Rectangle()
                .fill(colors.palette?.inset ?? Color(.secondarySystemBackground))
                .aspectRatio(2.0 / 3.0, contentMode: .fit)
                .overlay {
                    GeometryReader { geometry in
                        ContentLibraryPoster(path: movie.posterPath, size: geometry.size,
                                             style: .posterGrid, theme: colors)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: colors.posterRadius, style: .continuous))
                .shadow(color: colors.palette == nil ? .black.opacity(0.06) : .clear, radius: 4, y: 2)
                .accessibilityHidden(true)
            ContentMovieCaption(movie: movie, status: ownRatingStatus, style: .posterGrid, theme: colors)
                .padding(.horizontal, inset)
                .padding(.bottom, inset)
        }
        .modifier(ContentMovieSurface(movieID: movie.id, style: .posterGrid, theme: colors))
    }
}
