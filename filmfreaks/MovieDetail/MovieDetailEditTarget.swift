import Foundation

/// One film and list in the original activation. Display names grant no rights.
nonisolated struct MovieDetailEditTarget: Equatable, Sendable {
    let revisionID: UUID
    let movieID: UUID
    let isBacklog: Bool
    let context: MovieRatingWriteContext
}

nonisolated struct MovieWatchedDateSelection: Identifiable, Equatable, Sendable {
    let id: UUID
    let target: MovieDetailEditTarget
    let originalDate: Date?
    let proposedDate: Date
}
