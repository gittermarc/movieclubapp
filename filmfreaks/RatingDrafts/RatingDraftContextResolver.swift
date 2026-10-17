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
        baselineRatingID: UUID? = nil
    ) -> Rating? {
        if let identified = ratings.first(where: { $0.reviewerId == reviewerId }) {
            return identified
        }
        // A draft remembers the exact legacy contribution even after its member
        // is renamed. Never use this fallback for another known reviewer.
        if let baselineRatingID,
           let legacy = ratings.first(where: { $0.id == baselineRatingID && $0.reviewerId == nil }) {
            return legacy
        }
        let name = canonicalName(reviewerName)
        guard !name.isEmpty else { return nil }
        let legacyMatches = ratings.filter {
            $0.reviewerId == nil && canonicalName($0.reviewerName) == name
        }
        return legacyMatches.count == 1 ? legacyMatches.first : nil
    }

    private static func canonicalName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
