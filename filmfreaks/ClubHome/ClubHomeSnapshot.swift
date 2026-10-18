import Foundation

/// A projection is owned by both the group activation and the exact personal context.
/// Member/name changes invalidate a visible snapshot even when the selected UUID stays the same.
nonisolated struct ClubHomeContext: Equatable, Sendable {
    let writeContext: MovieRatingWriteContext
    let personalRatingContext: ContentPersonalRatingContext

    var selectedUserID: UUID? { personalRatingContext.selectedUser?.id }

    var hasCurrentMembers: Bool {
        personalRatingContext.writeContext == writeContext
            && personalRatingContext.groupId == RatingDraftKey.canonicalGroupId(writeContext.groupId)
            && personalRatingContext.userGroupId == personalRatingContext.groupId
    }

    var hasPersonalContext: Bool {
        hasCurrentMembers && personalRatingContext.isAvailable
    }
}

nonisolated struct ClubHomeYearlyGoal: Equatable, Sendable {
    let year: Int
    let watchedCount: Int
    let target: Int
    /// A suggested target is presentation only; reading this value never persists it.
    let isSuggestedDefault: Bool

    var progress: Double {
        guard target > 0 else { return 0 }
        return min(1, Double(watchedCount) / Double(target))
    }
}

nonisolated struct ClubHomeMovieNightSnapshot: Equatable, Sendable {
    let event: ClubHomeMovieNightInput
    let acceptedMemberCount: Int
    let currentMemberCount: Int
}

nonisolated struct ClubHomeSnapshot: Sendable {
    let context: ClubHomeContext
    let generatedAt: Date
    let nextMovieNight: ClubHomeMovieNightSnapshot?
    let pendingResponseEventIDs: [UUID]
    let missingRatingCount: Int
    let missingRatingPreview: [Movie]
    let yearlyGoal: ClubHomeYearlyGoal
    let activity: ContentActivityPreviewSnapshot?
    let insight: ClubHomeInsight?
    let nextRefreshAt: Date

    var pendingResponseCount: Int { pendingResponseEventIDs.count }
}
