import Foundation

/// A point-in-time comparison for the original stores. No credentials or file representation.
nonisolated struct CollectionExportValidity: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let memberActivationID: UUID
    let libraryRevision: UInt64
    let memberStateRevision: UInt64
    let selectedUser: User?
    let cloudRefreshRuntimeID: UUID
    let refreshSessionID: UUID
    let discoveryTicket: GroupDiscoveryTicket?

    @MainActor
    static func read(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?,
        expected: MovieRatingWriteContext, memberActivationID: UUID
    ) -> Result<Self, CollectionExportFailure> {
        // Never diagnose another group's cache when the caller has already lost its activation.
        guard !movies.isApplyingCloudUpdate, !movies.isApplyingRatingUpdate, !users.isApplyingCloudUpdate,
              movies.ratingWriteContext == expected, users.activeRefreshContext == expected,
              users.groupActivationID == memberActivationID,
              users.contextProvider.map({ $0() == expected }) ?? true else {
            return .failure(.unalignedStores)
        }
        // Never normalize a corrupt selection into an apparent local context.
        guard CloudKitRouting.normalizedGroupId(expected.groupId) == expected.groupId,
              CloudKitRouting.normalizedGroupId(users.currentGroupId) == users.currentGroupId else {
            return .failure(.invalidGroup)
        }
        // Keep the existing read gate as the authority, without building any taste input.
        guard MovieTasteSource.capture(movies: movies, users: users, expected: expected,
                                       memberActivationID: memberActivationID) != nil else {
            let key = movies.groupKey(expected.groupId)
            if movies.isRepairingMovieCache { return .failure(.repairingCache) }
            if movies.cacheLoadErrors[key] != nil { return .failure(.cacheLoadFailed) }
            if movies.ratingRestoreErrors[key] != nil { return .failure(.ratingRestoreFailed) }
            return .failure(.unalignedStores)
        }
        let access = CollectionExportAccess.check(groupID: expected.groupId, groups: groups)
        return access.map { ticket in
            Self(context: expected, memberActivationID: memberActivationID,
                 libraryRevision: movies.libraryRevision, memberStateRevision: users.memberStateRevision,
                 selectedUser: users.selectedUser, cloudRefreshRuntimeID: movies.cloudRefreshRuntimeID,
                 refreshSessionID: users.refreshSessionID, discoveryTicket: ticket)
        }
    }

    @MainActor
    func isCurrent(movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?) -> Bool {
        let current = Self.read(movies: movies, users: users, groups: groups,
                                expected: context, memberActivationID: memberActivationID)
        return current == .success(self)
    }
}
