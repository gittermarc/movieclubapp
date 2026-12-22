internal import SwiftUI

/// Group discovery is intentionally separate from movie/member sync and outbox counts.
struct SettingsGroupDiscoverySectionView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var groupStore: CloudKitGroupStore
    @EnvironmentObject private var movieStore: MovieStore
    @Environment(\.appRefreshAction) private var appRefresh
    @State private var isRetrying = false

    let groupName: String
    let groupID: String?

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 5) {
                Text("Aktuelle Gruppe: \(groupName)")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let groupID {
                    Text("Gruppen-ID: \(groupID)")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    if let entry = groupStore.discovery.entry(for: groupID) {
                        Text(GroupDiscoveryPresentation.badge(for: entry))
                            .font(.footnote.weight(.semibold))
                        Text(GroupDiscoveryPresentation.detail(for: entry))
                            .font(.footnote)
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .foregroundStyle(theme.text)
            .settingsRow()
            GroupDiscoveryStatusContentView(
                presentation: GroupDiscoveryPresentation(result: groupStore.discovery),
                accessibilityPrefix: "settings.discovery",
                isRetrying: isRetrying,
                onRetry: retryDiscovery
            )
            .settingsRow()
        } header: {
            Text("iCloud-Gruppen").foregroundStyle(theme.metadata)
        }
    }

    private func retryDiscovery() {
        guard !isRetrying else { return }
        let context = movieStore.ratingWriteContext
        isRetrying = true
        Task { @MainActor in
            defer { isRetrying = false }
            guard movieStore.ratingWriteContext == context else { return }
            _ = await appRefresh?(.groupsRetry, context)
        }
    }
}
