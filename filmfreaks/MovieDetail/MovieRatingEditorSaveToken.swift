import Foundation

/// Identifies the exact draft and destination that a save completion belongs to.
/// A fresh revision is issued on every input edit, including a change back to an older value.
nonisolated struct MovieRatingEditorSaveToken: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let movieID: UUID
    let reviewerID: UUID
    let draftRevision: UUID

    func matches(
        context: MovieRatingWriteContext,
        movieID: UUID,
        reviewerID: UUID?,
        draftRevision: UUID
    ) -> Bool {
        self.context == context
            && self.movieID == movieID
            && self.reviewerID == reviewerID
            && self.draftRevision == draftRevision
    }
}
