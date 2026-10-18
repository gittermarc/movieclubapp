import Foundation

/// Value-only read seam: a test reader never enables CloudKit writers or services.
@MainActor
protocol MemberCloudReading {
    func fetchMembers(forGroupId groupId: String) async throws -> [CloudKitUserStore.CloudMember]
}

extension CloudKitUserStore: MemberCloudReading {}

nonisolated struct MemberRefreshKey: Equatable, Sendable {
    let groupId: String
    let activationID: UUID
    let context: MovieRatingWriteContext?
    let sessionID: UUID
    let routingRevision: UUID
    let isAppOwned: Bool
}

nonisolated struct MemberRefreshReceipt: Sendable {
    let key: MemberRefreshKey
    let result: DomainRefreshResult

    func satisfies(_ requested: MemberRefreshKey) -> Bool {
        if key == requested { return true }
        return result == .succeeded && key.groupId == requested.groupId &&
            key.activationID == requested.activationID && key.context == requested.context &&
            key.sessionID == requested.sessionID && key.routingRevision == requested.routingRevision
    }
}
