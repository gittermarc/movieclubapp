import Foundation
internal import SwiftUI

/// A film identity in one activation, never an index into a changing collection.
nonisolated struct TimelineMovieDestination: Hashable {
    let movieID: UUID
    let groupID: String?
    let activationID: UUID

    init(movieID: UUID, context: MovieRatingWriteContext) {
        self.movieID = movieID
        self.groupID = context.groupId
        self.activationID = context.activationID
    }

    var context: MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: groupID, activationID: activationID)
    }
}

struct TimelineMovieDetailDestinationView: View {
    @EnvironmentObject private var movieStore: MovieStore
    let destination: TimelineMovieDestination

    var body: some View {
        if destination.context == movieStore.ratingWriteContext,
           let movie = movieStore.movies.first(where: { $0.id == destination.movieID }) {
            MovieDetailView(movie: binding(fallback: movie), isBacklog: false)
        } else {
            AppUnavailableNotice(title: "Film nicht verfügbar", systemImage: "film",
                                 message: "Die Gruppe wurde gewechselt oder der Film entfernt.")
        }
    }

    private func binding(fallback: Movie) -> Binding<Movie> {
        Binding(
            get: {
                guard destination.context == movieStore.ratingWriteContext else { return fallback }
                return movieStore.movies.first(where: { $0.id == destination.movieID }) ?? fallback
            },
            set: { updatedMovie in
                guard destination.context == movieStore.ratingWriteContext,
                      updatedMovie.id == destination.movieID,
                      let index = movieStore.movies.firstIndex(where: { $0.id == destination.movieID }) else { return }
                movieStore.movies[index] = updatedMovie
            }
        )
    }
}
