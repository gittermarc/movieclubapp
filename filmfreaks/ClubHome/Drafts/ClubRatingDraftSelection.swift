import Foundation

/// A metadata-only, short-lived intent. It never contains editable draft content.
nonisolated struct ClubRatingDraftSelection: Equatable, Sendable {
    let context: ClubHomeContext
    let scope: RatingDraftCatalogScope
    let requestID: UUID
    let storeRevision: UInt64
    let summary: RatingDraftSummary

    init?(context: ClubHomeContext, catalog: RatingDraftCatalogSnapshot, summary: RatingDraftSummary) {
        guard let scope = catalog.scope, summary.canResume,
              Self.matches(context: context, scope: scope),
              scope.allowedMovieIDs.contains(summary.key.movieId),
              summary.key.groupId == scope.groupId, summary.key.reviewerId == scope.reviewerId,
              catalog.summaries.contains(summary) else { return nil }
        self.context = context
        self.scope = scope
        self.requestID = catalog.requestID
        self.storeRevision = catalog.storeRevision
        self.summary = summary
    }

    func isCurrent(in catalog: RatingDraftCatalogSnapshot) -> Bool {
        catalog.scope == scope && catalog.requestID == requestID
            && catalog.storeRevision >= storeRevision && catalog.status != .unavailable
            && catalog.summaries.contains {
                $0.key == summary.key && $0.draftID == summary.draftID
                    && $0.revision == summary.revision && $0.updatedAt == summary.updatedAt && $0.canResume
            }
    }

    static func matches(context: ClubHomeContext, scope: RatingDraftCatalogScope) -> Bool {
        context.hasPersonalContext && context.writeContext == scope.writeContext
            && context.selectedUserID == scope.reviewerId
            && context.personalRatingContext.groupId == scope.groupId
            && context.personalRatingContext.userGroupId == scope.groupId
    }
}
