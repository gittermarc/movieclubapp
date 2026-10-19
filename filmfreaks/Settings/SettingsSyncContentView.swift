internal import SwiftUI

/// The same live inputs serve the compact entry and its native detail destination.
/// Reading this view starts no refresh and owns no domain store.
struct SettingsSyncContentView: View {
    enum Style { case summary, details }

    let style: Style
    var showsSync = true
    var showsGroups = true

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var groupStore: CloudKitGroupStore
    @EnvironmentObject private var networkMonitor: NetworkMonitor
    @Environment(\.appRefreshAction) private var appRefresh
    @State private var isRetryingSynchronization = false

    private var snapshot: SettingsSyncSnapshot {
        SettingsSyncSnapshot.make(
            groupID: movieStore.currentGroupId,
            groupName: movieStore.currentGroupName,
            memberGroupID: userStore.currentGroupId,
            isMovieSyncing: movieStore.isSyncing,
            moviePendingCount: movieStore.pendingCloudChangesCount,
            movieError: movieStore.lastCloudSyncError,
            movieLastSyncAt: movieStore.lastCloudSyncAt,
            isMemberSyncing: userStore.isSyncing,
            memberPendingCount: userStore.pendingCloudChangesCount,
            memberError: userStore.lastCloudSyncErrorMessage,
            memberLastSyncAt: userStore.lastCloudSyncSuccessAt
        )
    }

    var body: some View {
        let current = snapshot
        let status = current.status
        let presentation = SettingsSyncStatusPresentation.make(
            isOffline: !networkMonitor.isConnected,
            isSyncingNow: status.isSyncing,
            lastCloudSyncError: status.lastError,
            pendingCloudChangesCount: status.pendingChangesCount,
            lastCloudSyncAt: status.lastSyncAt
        )

        switch style {
        case .summary:
            SettingsSyncSummaryView(
                presentation: presentation,
                pendingChangesCount: status.pendingChangesCount,
                discovery: GroupDiscoveryPresentation(result: groupStore.discovery),
                showsSync: showsSync,
                showsGroups: showsGroups
            )
        case .details:
            SettingsSyncSectionView(
                presentation: presentation,
                groupName: current.groupName,
                groupID: current.groupID,
                onRetry: retrySynchronization,
                isRetryDisabled: !networkMonitor.isConnected || isRetryingSynchronization
            )
            SettingsGroupDiscoverySectionView(groupName: current.groupName, groupID: current.groupID)
        }
    }

    private func retrySynchronization() {
        guard !isRetryingSynchronization else { return }
        let context = movieStore.ratingWriteContext
        isRetryingSynchronization = true
        Task { @MainActor in
            defer { isRetryingSynchronization = false }
            guard movieStore.ratingWriteContext == context else { return }
            // This is still the app-owned rating retry, flush and completed-read boundary.
            _ = await appRefresh?(.settingsRetry, context)
        }
    }
}
