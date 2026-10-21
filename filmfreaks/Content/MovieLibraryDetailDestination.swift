internal import SwiftUI

/// Stores an identity and activation, never a captured Movie as a navigation value.
struct MovieLibraryDetailDestination: View {
    @EnvironmentObject private var movieStore: MovieStore

    let selection: AppMovieSelection
    var draftStore: RatingDraftStore? = nil
    var onRatingRequest: ((MovieRatingFlowRequest) -> Void)? = nil
    var ratingStatusRevision: UUID? = nil

    private var resolution: MovieLibrarySelectionResolver.Resolution? {
        MovieLibrarySelectionResolver.resolve(
            selection,
            context: movieStore.ratingWriteContext,
            watchedMovies: movieStore.movies,
            backlogMovies: movieStore.backlogMovies
        )
    }

    var body: some View {
        if let resolution {
            MovieDetailView(movie: currentMovie, isBacklog: resolution.isBacklog, draftStore: draftStore,
                            onRatingRequest: onRatingRequest, externalRatingStatusRevision: ratingStatusRevision)
                .accessibilityIdentifier("shell.movies.detail.\(selection.movieID.uuidString)")
                .appShellUITestMovieDetailProbe()
        } else {
            ContentUnavailableView(
                "Film nicht verfügbar",
                systemImage: "film",
                description: Text("Die Gruppe wurde gewechselt oder der Film entfernt.")
            )
            .accessibilityIdentifier("shell.movies.unavailable")
        }
    }

    private var currentMovie: Binding<Movie> {
        let expectedIsBacklog = resolution?.isBacklog
        return Binding(
            get: {
                resolution?.movie ?? Movie(id: selection.movieID, title: "Film nicht verfügbar", year: "")
            },
            set: { updated in
                guard selection.isCurrent(in: movieStore.ratingWriteContext),
                      updated.id == selection.movieID,
                      let expectedIsBacklog,
                      resolution?.isBacklog == expectedIsBacklog else { return }
                if !expectedIsBacklog,
                   let index = movieStore.movies.firstIndex(where: { $0.id == selection.movieID }) {
                    movieStore.movies[index] = updated
                } else if expectedIsBacklog,
                          let index = movieStore.backlogMovies.firstIndex(where: { $0.id == selection.movieID }) {
                    movieStore.backlogMovies[index] = updated
                }
            }
        )
    }
}
