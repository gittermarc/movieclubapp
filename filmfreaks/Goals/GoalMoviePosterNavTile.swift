//
//  GoalMoviePosterNavTile.swift
//  filmfreaks
//

internal import SwiftUI

/// Poster tile that navigates to `MovieDetailView` when the movie exists in the current `MovieStore`.
struct GoalMoviePosterNavTile: View {

    let movie: Movie
    var size: CGSize = .init(width: 60, height: 90)
    var cornerRadius: CGFloat = 10

    @EnvironmentObject var movieStore: MovieStore
    @MovieDetailTheme private var theme

    var body: some View {
        if let idx = movieStore.movies.firstIndex(where: { $0.id == movie.id }) {
            NavigationLink {
                MovieDetailView(
                    movie: $movieStore.movies[idx],
                    isBacklog: false
                )
                .appShellContextInset()
            } label: {
                poster
            }
            .buttonStyle(.plain)
            .accessibilityLabel(movie.title)
        } else {
            poster
        }
    }

    private var poster: some View {
        GoalPosterTileView(movie: movie, size: size, cornerRadius: cornerRadius, palette: theme.palette)
    }
}
