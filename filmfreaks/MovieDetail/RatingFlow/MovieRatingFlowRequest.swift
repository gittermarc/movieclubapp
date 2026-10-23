import Foundation

/// Captures presentation intent, never a row index or a writable Movie snapshot.
nonisolated struct MovieRatingFlowRequest: Identifiable, Equatable, Sendable {
    enum Entry: String, Sendable {
        case ownRating
        case groupRatings

        /// Navigation name for the existing read-first group ratings area.
        nonisolated static var allRatings: Self { .groupRatings }
    }

    let id: UUID
    let movieId: UUID
    let writeContext: MovieRatingWriteContext
    let entry: Entry
    let resumeDraft: ClubRatingDraftSelection?
    let continuationID: UUID?

    init(movieId: UUID, writeContext: MovieRatingWriteContext, entry: Entry,
         resumeDraft: ClubRatingDraftSelection? = nil, continuationID: UUID? = nil) {
        self.id = UUID()
        self.movieId = movieId
        self.writeContext = writeContext
        self.entry = entry
        self.resumeDraft = resumeDraft
        self.continuationID = continuationID
    }
}
