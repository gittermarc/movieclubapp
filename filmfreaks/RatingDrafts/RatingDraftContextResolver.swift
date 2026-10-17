import Foundation

/// Resolves editor ownership without borrowing a member from a different group.
/// Display names only resolve uniquely identifiable legacy ratings; draft keys
/// always use the selected member's stable identity.
nonisolated enum RatingDraftContextResolver {
    static func context(
        groupId: String?, userGroupId: String?, selectedUser: User?, members: [User],
        movieId: UUID, writeContext: MovieRatingWriteContext
    ) -> RatingDraftEditorContext? {
        let group = RatingDraftKey.canonicalGroupId(groupId)
        guard group == RatingDraftKey.canonicalGroupId(userGroupId),
              group == RatingDraftKey.canonicalGroupId(writeContext.groupId),
              let selectedUser,
              let member = members.first(where: { $0.id == selectedUser.id }) else { return nil }
        return RatingDraftEditorContext(
            key: RatingDraftKey(groupId: groupId, movieId: movieId, reviewerId: member.id),
            writeContext: writeContext,
            reviewerName: member.name
        )
    }

    static func rating(
        in ratings: [Rating], reviewerId: UUID, reviewerName: String,
        members: [User], baselineRatingID: UUID? = nil
    ) -> Rating? {
        OwnMovieRatingResolver.rating(
            in: ratings, reviewerId: reviewerId, reviewerName: reviewerName,
            members: members, baselineRatingID: baselineRatingID
        )
    }
}
