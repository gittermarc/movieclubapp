import Foundation

/// A shared read receipt, never an alternative draft cache or writer.
@MainActor
struct RatingDraftReadBatch {
    let id: UUID
    let versions: [RatingDraftKey: UUID]
    let task: Task<[RatingDraftKey: Result<RatingDraft?, any Error>], Never>
}
