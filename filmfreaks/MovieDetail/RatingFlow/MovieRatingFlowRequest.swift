import Foundation

/// Captures presentation intent, never a row index or a writable Movie snapshot.
nonisolated struct MovieRatingFlowRequest: Identifiable, Equatable, Sendable {
    enum Entry: String, Sendable {
        case ownRating
        case groupRatings
    }

    let id: UUID
    let movieId: UUID
    let writeContext: MovieRatingWriteContext
    let entry: Entry

    init(movieId: UUID, writeContext: MovieRatingWriteContext, entry: Entry) {
        self.id = UUID()
        self.movieId = movieId
        self.writeContext = writeContext
        self.entry = entry
    }
}
