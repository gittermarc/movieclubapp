import Foundation

/// Copy-on-write inputs from a completed publication. No list is exposed before validation.
nonisolated struct CollectionExportSource: Sendable {
    private let validity: CollectionExportValidity
    private let watched: [Movie]
    private let backlog: [Movie]
    private let members: [User]

    @MainActor
    static func capture(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?,
        expected: MovieRatingWriteContext, memberActivationID: UUID
    ) -> Result<Self, CollectionExportFailure> {
        let validity = CollectionExportValidity.read(movies: movies, users: users, groups: groups,
                                                     expected: expected, memberActivationID: memberActivationID)
        return validity.map { stamp in
            Self(validity: stamp, watched: movies.movies, backlog: movies.backlogMovies, members: users.users)
        }
    }

    @MainActor
    func isCurrent(movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?) -> Bool {
        validity.isCurrent(movies: movies, users: users, groups: groups)
    }

    func matches(_ expected: CollectionExportValidity) -> Bool {
        validity == expected
    }

    /// Always leave the caller's actor, including with approachable concurrency enabled.
    /// Membership comes from the lists. No rating, date or remote ID affects inclusion.
    @concurrent
    func validated() async throws -> CollectionExportInventory {
        try Task.checkCancellation()
        let group = RatingDraftKey.canonicalGroupId(validity.context.groupId)
        var seen = Set<UUID>()
        seen.reserveCapacity(watched.count)
        for movie in watched {
            try Task.checkCancellation()
            try checkOrigin(movie, group: group)
            guard seen.insert(movie.id).inserted else { throw CollectionExportFailure.duplicateMovieID }
        }
        var pending = Set<UUID>()
        pending.reserveCapacity(backlog.count)
        for movie in backlog {
            try Task.checkCancellation()
            try checkOrigin(movie, group: group)
            guard !seen.contains(movie.id) else { throw CollectionExportFailure.overlappingLists }
            guard pending.insert(movie.id).inserted else { throw CollectionExportFailure.duplicateMovieID }
        }
        return CollectionExportInventory(validity: validity, watched: watched, backlog: backlog, members: members)
    }

    private func checkOrigin(_ movie: Movie, group: String?) throws {
        if let origin = RatingDraftKey.canonicalGroupId(movie.groupId), origin != group {
            throw CollectionExportFailure.foreignMovie
        }
    }
}

/// For local projection only. These models and the validity stamp must never reach an encoder.
nonisolated struct CollectionExportInventory: Sendable {
    let validity: CollectionExportValidity
    let watched: [Movie]
    let backlog: [Movie]
    let members: [User]

    var selectedUser: User? { validity.selectedUser }

    fileprivate init(validity: CollectionExportValidity, watched: [Movie], backlog: [Movie], members: [User]) {
        self.validity = validity
        self.watched = watched
        self.backlog = backlog
        self.members = members
    }
}
