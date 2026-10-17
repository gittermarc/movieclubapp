import Foundation

/// Shared by snapshots and Content's compatibility helpers. Ownership is
/// resolved only by OwnMovieRatingResolver, including its unique legacy rule.
nonisolated enum ContentMovieFilterRules {
    static func passesPersonFilter(
        _ movie: Movie, isBacklog: Bool, user: User?, members: [User]
    ) -> Bool {
        guard let user else { return true }
        if isBacklog {
            guard let suggestedBy = movie.suggestedBy else { return false }
            return suggestedBy.lowercased() == user.name.lowercased()
        }
        return OwnMovieRatingResolver.rating(
            in: movie.ratings, reviewerId: user.id, reviewerName: user.name,
            members: members
        ) != nil
    }

    static func passesPersonalFilter(
        status: ContentOwnRatingStatus, filter: ContentPersonalRatingFilter,
        isBacklog: Bool
    ) -> Bool {
        isBacklog || filter == .all || status == .missing
    }
}

nonisolated enum ContentMovieItemsEmptyState: Equatable, Sendable {
    case emptySource
    case noMatches
    case noMissingOwnRatings
    case needsMember
    case loading
}
