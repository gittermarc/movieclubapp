import Foundation

/// Search data belongs to a group; user actions also belong to a profile epoch.
nonisolated struct MovieSearchActionContext: Equatable, Sendable {
    let writeContext: MovieRatingWriteContext
    let profileActivationID: UUID
}
