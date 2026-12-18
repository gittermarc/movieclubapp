import Foundation

/// Short-lived authority for one library snapshot. No second collection
/// and no dependency on the person selected in the suggestions filter.
nonisolated struct ContentBacklogTaste: Equatable, Sendable {
    let scope: MovieTasteScope
    let memberGroupID: String?
    let members: [User]
    let isAvailable: Bool
    let revision: UInt64

    init(scope: MovieTasteScope, memberGroupID: String?, members: [User],
         isAvailable: Bool = true, revision: UInt64 = 0) {
        self.scope = scope
        self.memberGroupID = memberGroupID
        self.members = members
        self.isAvailable = isAvailable
        self.revision = revision
    }

    @MainActor
    static func capture(movies: MovieStore, users: UserStore) -> Self {
        let scope = MovieTasteScope(context: movies.ratingWriteContext,
                                    memberActivationID: users.groupActivationID)
        // The same PR01 gate as Discovery, including cache repair and
        // unconfirmed local rating restores. No profile is computed here.
        let allowed = MovieTasteSource.capture(movies: movies, users: users, expected: scope.context,
                                               memberActivationID: scope.memberActivationID) != nil
        return Self(scope: scope, memberGroupID: users.currentGroupId, members: users.users,
                    isAvailable: allowed, revision: movies.libraryRevision)
    }

    /// Once the actual fields have been compared a repeated identical
    /// publication can reuse the existing calculation.
    var profile: Self {
        Self(scope: scope, memberGroupID: memberGroupID, members: members, isAvailable: isAvailable)
    }

    func source(watched: [Movie], backlog: [Movie], context: ContentPersonalRatingContext) -> MovieTasteSource? {
        guard isAvailable, scope.context == context.writeContext,
              RatingDraftKey.canonicalGroupId(scope.context.groupId) == context.groupId,
              RatingDraftKey.canonicalGroupId(memberGroupID) == context.userGroupId,
              members == context.members else { return nil }
        return MovieTasteSource(scope: scope, memberGroupID: memberGroupID,
                                watched: watched, backlog: backlog, members: members)
    }
}
