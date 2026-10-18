import Foundation

/// Settings describe the movie collection's active group. Member status can be
/// published briefly for a different group during a protected group activation.
nonisolated struct SettingsSyncSnapshot: Equatable, Sendable {
    let groupName: String
    let groupID: String?
    let status: CloudSyncStatusSummary

    @MainActor
    static func make(
        groupID: String?,
        groupName: String?,
        memberGroupID: String?,
        isMovieSyncing: Bool,
        moviePendingCount: Int,
        movieError: String?,
        movieLastSyncAt: Date?,
        isMemberSyncing: Bool,
        memberPendingCount: Int,
        memberError: String?,
        memberLastSyncAt: Date?
    ) -> SettingsSyncSnapshot {
        let groupID = CloudKitRouting.normalizedGroupId(groupID)
        let memberStatusMatches = groupID == CloudKitRouting.normalizedGroupId(memberGroupID)
        let trimmedName = groupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let displayName = groupID == nil ? "Lokale Sammlung" : (trimmedName.isEmpty ? "Gruppe" : trimmedName)

        return SettingsSyncSnapshot(
            groupName: displayName,
            groupID: groupID,
            status: CloudSyncStatusSummary.make(
                isMovieSyncing: isMovieSyncing,
                moviePendingCount: moviePendingCount,
                movieError: movieError,
                movieLastSyncAt: movieLastSyncAt,
                isMemberSyncing: memberStatusMatches && isMemberSyncing,
                memberPendingCount: memberStatusMatches ? memberPendingCount : 0,
                memberError: memberStatusMatches ? memberError : nil,
                memberLastSyncAt: memberStatusMatches ? memberLastSyncAt : nil
            )
        )
    }
}
