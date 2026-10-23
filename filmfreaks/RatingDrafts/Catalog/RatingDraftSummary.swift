import Foundation

/// Metadata only. Review text, scores and baseline never leave the draft owner.
nonisolated struct RatingDraftSummary: Equatable, Identifiable, Sendable {
    nonisolated enum Status: Equatable, Sendable {
        case loading
        case ready
        case failed(String)
    }

    let key: RatingDraftKey
    let draftID: UUID?
    let revision: UUID?
    let updatedAt: Date?
    let status: Status

    var id: RatingDraftKey { key }
    var canResume: Bool { draftID != nil && revision != nil }
}

/// Explicit read bounds. The activation tokens are presentation rights, never
/// persisted identity and never inferred from a display name.
nonisolated struct RatingDraftCatalogScope: Equatable, Sendable {
    let allowedMovieIDs: Set<UUID>
    let groupId: String?
    let reviewerId: UUID
    let writeContext: MovieRatingWriteContext
    let profileActivationID: UUID
    let memberGroupActivationID: UUID

    init?(allowedMovieIDs: Set<UUID>, groupId: String?, reviewerId: UUID,
          writeContext: MovieRatingWriteContext, profileActivationID: UUID,
          memberGroupActivationID: UUID) {
        let group = RatingDraftKey.canonicalGroupId(groupId)
        guard group == RatingDraftKey.canonicalGroupId(writeContext.groupId) else { return nil }
        self.allowedMovieIDs = allowedMovieIDs
        self.groupId = group
        self.reviewerId = reviewerId
        self.writeContext = writeContext
        self.profileActivationID = profileActivationID
        self.memberGroupActivationID = memberGroupActivationID
    }

    var keys: Set<RatingDraftKey> {
        Set(allowedMovieIDs.map { RatingDraftKey(groupId: groupId, movieId: $0, reviewerId: reviewerId) })
    }
}
