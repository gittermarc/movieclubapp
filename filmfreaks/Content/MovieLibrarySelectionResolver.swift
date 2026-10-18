import Foundation

/// Resolves one window's detail target against current collection values only.
nonisolated enum MovieLibrarySelectionResolver {
    nonisolated struct Resolution {
        let movie: Movie
        let isBacklog: Bool
    }

    static func resolve(
        _ selection: AppMovieSelection,
        context: MovieRatingWriteContext,
        watchedMovies: [Movie],
        backlogMovies: [Movie]
    ) -> Resolution? {
        guard selection.isCurrent(in: context) else { return nil }
        if let movie = watchedMovies.first(where: { $0.id == selection.movieID }) {
            return Resolution(movie: movie, isBacklog: false)
        }
        if let movie = backlogMovies.first(where: { $0.id == selection.movieID }) {
            return Resolution(movie: movie, isBacklog: true)
        }
        return nil
    }
}
