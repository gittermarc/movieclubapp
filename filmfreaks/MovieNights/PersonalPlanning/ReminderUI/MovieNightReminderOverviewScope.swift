import Foundation

/// Display names never take part in membership or preference selection.
nonisolated struct MovieNightReminderOverviewScope: Equatable, Sendable {
    let groupID: String
    let memberID: UUID
    let groupName: String
    let memberName: String

    func contains(_ key: MovieNightReminderKey) -> Bool {
        key.groupID == groupID && key.memberID == memberID
    }
}

@MainActor
final class MovieNightReminderOverviewRequest {
    let scope: MovieNightReminderOverviewScope
    let identity: MovieNightPresentationIdentity

    init?(movies: MovieStore, users: UserStore, nights: MovieNightStore) {
        guard let groupID = movies.ratingWriteContext.groupId, !groupID.isEmpty,
              users.currentGroupId == groupID, let member = users.selectedUser,
              users.users.contains(where: { $0.id == member.id }) else { return nil }
        let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        guard identity.isCurrent else { return nil }
        scope = MovieNightReminderOverviewScope(groupID: groupID, memberID: member.id,
            groupName: movies.currentGroupName ?? groupID, memberName: member.name)
        self.identity = identity
    }
}
