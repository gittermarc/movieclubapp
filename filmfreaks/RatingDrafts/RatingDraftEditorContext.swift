import Foundation

/// An editor activation is narrower than the durable draft key. Leaving and
/// reopening a group must not give an earlier save authority over new input.
nonisolated struct RatingDraftEditorContext: Equatable, Sendable {
    let key: RatingDraftKey
    let writeContext: MovieRatingWriteContext
    let reviewerName: String

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.key == rhs.key && lhs.writeContext == rhs.writeContext
    }
}

/// Captured before a save task starts. The raw draft and the explicitly submitted
/// (normalized) payload deliberately remain separate values.
nonisolated struct RatingDraftSubmission: Equatable, Sendable {
    let id: UUID
    let editorGeneration: UUID
    let context: RatingDraftEditorContext
    let lineageID: UUID
    let revision: UUID
    let content: RatingDraftContent
    let baseline: Rating?
    let submittedRating: Rating

    var key: RatingDraftKey { context.key }
}
