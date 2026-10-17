import Foundation

nonisolated enum OwnMovieRatingResolution: Equatable, Sendable {
    case rating(Rating)
    case missing
    case ambiguous
    case unavailable
}

/// Resolves a saved contribution without treating display names as identities.
/// Text-only and Fazit-only contributions have the same ownership as scored ones.
nonisolated enum OwnMovieRatingResolver {
    static func rating(
        in ratings: [Rating], selectedUser: User?, members: [User],
        baselineRatingID: UUID? = nil
    ) -> Rating? {
        if case .rating(let rating) = resolution(
            in: ratings, selectedUser: selectedUser, members: members,
            baselineRatingID: baselineRatingID
        ) { return rating }
        return nil
    }

    static func rating(
        in ratings: [Rating], reviewerId: UUID, reviewerName: String,
        members: [User], baselineRatingID: UUID? = nil
    ) -> Rating? {
        if case .rating(let rating) = resolution(
            in: ratings, reviewerId: reviewerId, reviewerName: reviewerName,
            members: members, baselineRatingID: baselineRatingID
        ) { return rating }
        return nil
    }

    static func resolution(
        in ratings: [Rating], selectedUser: User?, members: [User],
        baselineRatingID: UUID? = nil
    ) -> OwnMovieRatingResolution {
        guard let selectedUser,
              let member = members.first(where: { $0.id == selectedUser.id }) else { return .unavailable }
        return resolution(
            in: ratings, reviewerId: member.id, reviewerName: member.name,
            members: members, baselineRatingID: baselineRatingID
        )
    }

    static func resolution(
        in ratings: [Rating], reviewerId: UUID, reviewerName: String,
        members: [User], baselineRatingID: UUID? = nil
    ) -> OwnMovieRatingResolution {
        if let identified = ratings.first(where: { $0.reviewerId == reviewerId }) {
            return .rating(identified)
        }
        // A draft may retain the exact original legacy contribution after a
        // rename. Its stable draft key already established that ownership.
        if let baselineRatingID,
           let legacy = ratings.first(where: { $0.id == baselineRatingID && $0.reviewerId == nil }) {
            return .rating(legacy)
        }
        let name = canonicalName(reviewerName)
        guard !name.isEmpty else { return .missing }
        let matchingRatings = ratings.filter {
            $0.reviewerId == nil && canonicalName($0.reviewerName) == name
        }
        guard !matchingRatings.isEmpty else { return .missing }
        let matchingMembers = members.filter { canonicalName($0.name) == name }
        guard matchingMembers.count == 1, matchingMembers.first?.id == reviewerId,
              matchingRatings.count == 1, let legacy = matchingRatings.first else { return .ambiguous }
        return .rating(legacy)
    }

    private static func canonicalName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
