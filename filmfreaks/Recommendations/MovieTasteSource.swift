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
        let group = RatingDraftKey.canonicalGroupId(scope.context.groupId)
        var index = MovieTasteReviewerIndex(members: members, groupID: scope.context.groupId)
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
            let contributions = index.resolve(movie.ratings)
            guard !contributions.isEmpty else { continue }
            films[movie.id] = MovieTasteFilm(
                watchedDate: movie.watchedDate, features: MovieTasteFeature.extract(from: movie),
                contributions: contributions
            )
        }
        return MovieTasteInput(scope: scope, memberIDs: index.memberIDs, films: films)
    }
}
