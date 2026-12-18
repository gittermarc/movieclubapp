import Foundation

/// Short-lived copy-on-write capture. Only capture touches actors. Projection
/// and calculation can run together off the actor, with no reread of the stores.
nonisolated struct MovieTasteSource: Sendable {
    let scope: MovieTasteScope
    private let watched: [Movie]
    private let backlog: [Movie]
    private let members: [User]

    @MainActor
    static func capture(
        movies: MovieStore, users: UserStore, expected: MovieRatingWriteContext,
        memberActivationID: UUID
    ) -> MovieTasteSource? {
        let key = movies.groupKey(expected.groupId)
        guard movies.ratingWriteContext == expected,
              users.activeRefreshContext == expected,
              users.groupActivationID == memberActivationID,
              !movies.isRepairingMovieCache,
              movies.cacheLoadErrors[key] == nil,
              movies.ratingRestoreErrors[key] == nil else { return nil }
        return MovieTasteSource(
            scope: .init(context: expected, memberActivationID: memberActivationID),
            memberGroupID: users.currentGroupId, watched: movies.movies,
            backlog: movies.backlogMovies, members: users.users
        )
    }

    /// Arrays must belong to the supplied activation. A historical nil film
    /// group can inherit that scope only from its published watched list.
    init?(
        scope: MovieTasteScope, memberGroupID: String?,
        watched: [Movie], backlog: [Movie], members: [User]
    ) {
        guard RatingDraftKey.canonicalGroupId(scope.context.groupId)
                == RatingDraftKey.canonicalGroupId(memberGroupID) else { return nil }
        self.scope = scope
        self.watched = watched
        self.backlog = backlog
        self.members = members
    }

    func input() -> MovieTasteInput {
        input(only: nil)
    }

    /// A picker can only narrow the audience of its own complete snapshot.
    /// Comparing the roster before name resolution also protects legacy reviews.
    func matches(members: [User], watched: [Movie], backlog: [Movie]) -> Bool {
        self.members == members && self.watched == watched && self.backlog == backlog
    }

    /// Invalid membership and a valid member without a suitable seed are
    /// distinct. Neither case may silently inherit the club's seed plan.
    func personalRecommendations(for memberID: UUID) -> MoviePersonalRecommendations? {
        MoviePersonalRecommendations(memberID: memberID, input: input(only: memberID), watched: watched)
    }

    private func input(only memberID: UUID?) -> MovieTasteInput {
        let group = RatingDraftKey.canonicalGroupId(scope.context.groupId)
        var index = MovieTasteReviewerIndex(members: members, groupID: scope.context.groupId)
        let audience = memberID.map(MovieTasteAudience.member) ?? .club
        let selected = audience.resolve(in: index.memberIDs)
        guard !selected.isEmpty else { return MovieTasteInput(scope: scope, memberIDs: [], films: [:]) }
        var occupied = Set(backlog.map(\.id))
        var films: [UUID: MovieTasteFilm] = [:]
        for movie in watched {
            // Count all occurrences, including foreign or unscored duplicates.
            guard occupied.insert(movie.id).inserted else {
                films.removeValue(forKey: movie.id)
                continue
            }
            let origin = RatingDraftKey.canonicalGroupId(movie.groupId)
            guard origin == nil || origin == group else { continue }
            // Legacy names are resolved against the complete group before
            // narrowing. Keep the member's low scores and text reviews too.
            var contributions = index.resolve(movie.ratings)
            if let memberID {
                guard let own = contributions[memberID] else { continue }
                contributions = [memberID: own]
            }
            guard !contributions.isEmpty else { continue }
            films[movie.id] = MovieTasteFilm(
                watchedDate: movie.watchedDate, features: MovieTasteFeature.extract(from: movie),
                contributions: contributions
            )
        }
        return MovieTasteInput(scope: scope, memberIDs: selected, films: films)
    }
}
