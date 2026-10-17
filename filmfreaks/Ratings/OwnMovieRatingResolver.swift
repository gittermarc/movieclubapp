import Foundation

/// Resolves a saved contribution without treating display names as identities.
/// Text-only and Fazit-only contributions have the same ownership as scored ones.
nonisolated enum OwnMovieRatingResolver {
    static func rating(
        in ratings: [Rating], selectedUser: User?, members: [User],
        baselineRatingID: UUID? = nil
    ) -> Rating? {
        guard let selectedUser,
              let member = members.first(where: { $0.id == selectedUser.id }) else { return nil }
        return rating(
            in: ratings, reviewerId: member.id, reviewerName: member.name,
            members: members, baselineRatingID: baselineRatingID
        )
    }

    static func rating(
        in ratings: [Rating], reviewerId: UUID, reviewerName: String,
        members: [User], baselineRatingID: UUID? = nil
    ) -> Rating? {
        if let identified = ratings.first(where: { $0.reviewerId == reviewerId }) {
            return identified
        }
        // A draft may retain the exact original legacy contribution after a
        // rename. Its stable draft key already established that ownership.
        if let baselineRatingID,
           let legacy = ratings.first(where: { $0.id == baselineRatingID && $0.reviewerId == nil }) {
            return legacy
        }
        let name = canonicalName(reviewerName)
        guard !name.isEmpty else { return nil }
        let matchingMembers = members.filter { canonicalName($0.name) == name }
        guard matchingMembers.count == 1, matchingMembers.first?.id == reviewerId else { return nil }
        let matchingRatings = ratings.filter {
            $0.reviewerId == nil && canonicalName($0.reviewerName) == name
        }
        return matchingRatings.count == 1 ? matchingRatings.first : nil
    }

    private static func canonicalName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
