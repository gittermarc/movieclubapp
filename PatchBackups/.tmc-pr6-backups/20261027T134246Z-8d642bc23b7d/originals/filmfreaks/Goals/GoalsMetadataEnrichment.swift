import Foundation

/// Applies only goal-matching fields, to the latest surviving original films, without suspension.
@MainActor
enum GoalsMetadataEnrichment {
    struct Update {
        let sourceMovie: Movie
        let patch: MovieMetadataLoadedMoviePatch
    }

    static func apply(
        _ updates: [Update], types: Set<ViewingCustomGoalType>,
        context: MovieRatingWriteContext, movieStore: MovieStore
    ) {
        guard movieStore.ratingWriteContext == context else { return }
        var movies = movieStore.movies
        for update in updates {
            let source = update.sourceMovie
            guard let index = movies.firstIndex(where: { $0.id == source.id }),
                  movies[index].tmdbId == source.tmdbId,
                  movies[index].groupId == source.groupId else { continue }
            let patch = update.patch
            // A newer metadata edit made while fetching takes priority. Ratings and user fields
            // are always read from the latest movie rather than restored from the request snapshot.
            if types.contains(.genre) {
                if movies[index].genres == source.genres, let value = patch.genres { movies[index].genres = value }
                if movies[index].genreIds == source.genreIds, let value = patch.genreIds { movies[index].genreIds = value }
            }
            if types.contains(.keyword) {
                if movies[index].keywords == source.keywords, let value = patch.keywords { movies[index].keywords = value }
                if movies[index].keywordIds == source.keywordIds, let value = patch.keywordIds { movies[index].keywordIds = value }
            }
            if types.contains(.director), movies[index].directors == source.directors,
               let value = patch.directors { movies[index].directors = value }
        }
        if movies != movieStore.movies { movieStore.movies = movies }
    }
}
