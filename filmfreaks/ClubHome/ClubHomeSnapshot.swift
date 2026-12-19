import Foundation

/// A projection is owned by both the group activation and the exact personal context.
/// Member/name changes invalidate a visible snapshot even when the selected UUID stays the same.
nonisolated struct ClubHomeContext: Equatable, Sendable {
    let writeContext: MovieRatingWriteContext
    let personalRatingContext: ContentPersonalRatingContext
    let personalActivationID: UUID?

    init(
        writeContext: MovieRatingWriteContext, personalRatingContext: ContentPersonalRatingContext,
        personalActivationID: UUID? = nil
    ) {
        self.writeContext = writeContext
        self.personalRatingContext = personalRatingContext
        self.personalActivationID = personalActivationID
    }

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
    let isAvailable: Bool

    init(year: Int, watchedCount: Int, target: Int, isSuggestedDefault: Bool, isAvailable: Bool = true) {
        self.year = year
        self.watchedCount = watchedCount
        self.target = target
        self.isSuggestedDefault = isSuggestedDefault
        self.isAvailable = isAvailable
    }

    var hasExplicitTarget: Bool { isAvailable && !isSuggestedDefault && target > 0 }

    var progress: Double {
        guard isAvailable, target > 0 else { return 0 }
        return min(1, max(0, Double(watchedCount) / Double(target)))
    }
}

nonisolated struct ClubHomeMovieNightSnapshot: Equatable, Sendable {
    let event: ClubHomeMovieNightInput
    let acceptedMemberCount: Int
    let currentMemberCount: Int
    let ownResponse: ClubHomeOwnResponse
    let timing: ClubHomeMovieNightTiming
    var effectiveStatus: MovieNightEvent.Status? = nil
    var declinedMemberCount: Int = 0
    var openMemberCount: Int = 0
}

nonisolated enum ClubHomeOwnResponse: Equatable, Sendable {
    case unavailable
    case pending
    case needsAnswer
    case accepted
    case declined
}

/// Availability is projected with the data so a failed cache is never shown as
/// an empty collection or a completed personal task.
nonisolated struct ClubHomeSourceState: Equatable, Sendable {
    let isLoading: Bool
    let refreshMessage: String?
    let isCollectionAvailable: Bool
    private let isYearInReviewAvailable: Bool

    init(isLoading: Bool = false, refreshMessage: String? = nil, isCollectionAvailable: Bool = true,
         isYearInReviewAvailable: Bool = true) {
        self.isLoading = isLoading
        self.refreshMessage = refreshMessage
        self.isCollectionAvailable = isCollectionAvailable
        self.isYearInReviewAvailable = isYearInReviewAvailable
    }

    /// Valid empty groups and groups without a selected profile can open the club report.
    func canOpenYearInReview(in context: ClubHomeContext) -> Bool {
        isCollectionAvailable && isYearInReviewAvailable && context.hasCurrentMembers
    }

    static let ready = ClubHomeSourceState()
    static let yearInReviewUnavailable =
        "Der Jahresrückblick ist verfügbar, sobald Filme und Mitglieder eurer Gruppe wieder zuverlässig zugeordnet sind."
}

nonisolated struct ClubHomeSnapshot: Sendable {
    let context: ClubHomeContext
    let generatedAt: Date
    let nextMovieNight: ClubHomeMovieNightSnapshot?
    let pendingResponseEventIDs: [UUID]
    let pendingResponseNights: [ClubHomeMovieNightSnapshot]
    let missingRatingCount: Int
    let missingRatingMovieIDs: [UUID]
    let missingRatingPreview: [Movie]
    let personalRatingsState: ClubHomePersonalRatingsState
    let watchedMovieCount: Int
    let undatedMovieCount: Int
    let sourceState: ClubHomeSourceState
    let yearlyGoal: ClubHomeYearlyGoal
    let activity: ContentActivityPreviewSnapshot?
    let insight: ClubHomeInsight?
    let nextRefreshAt: Date

    var pendingResponseCount: Int { pendingResponseEventIDs.count }
}
