//
//  SettingsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 02.01.26.
//

internal import SwiftUI
internal import UIKit

struct SettingsView: View {

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var networkMonitor: NetworkMonitor
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appRefreshAction) private var appRefresh

    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    private var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    @State private var showClearCacheConfirm = false
    @State private var isClearingCache = false

    @State private var isLoadingCacheSize = false
    @State private var cacheSizeText: String = "—"

    @State private var showToast = false
    @State private var toastMessage: String = ""
    @State private var isRetryingSynchronization = false
    @State private var searchText = ""

    private var visibleSections: Set<SettingsSearchSection> {
        Set(SettingsSearchSection.matching(searchText))
    }

    private var versionString: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String

        let shortText = (short?.isEmpty == false) ? short! : "—"
        let buildText = (build?.isEmpty == false) ? build! : "—"

        if buildText == "—" { return shortText }
        if shortText == "—" { return buildText }
        return "\(shortText) (\(buildText))"
    }

    private var watchProvidersRegionLabel: String {
        let device = WatchProvidersRegionSettings.deviceRegionCode()
        let stored = watchProvidersRegionCode.trimmingCharacters(in: .whitespacesAndNewlines)

        if stored.isEmpty {
            let name = WatchProvidersRegionSettings.germanDisplayName(for: device)
            let flag = WatchProvidersRegionSettings.flagEmoji(for: device)
            return "Automatisch (\(flag) \(name))"
        }

        let effective = WatchProvidersRegionSettings.effectiveRegionCode(from: stored) ?? device
        let name = WatchProvidersRegionSettings.germanDisplayName(for: effective)
        let flag = WatchProvidersRegionSettings.flagEmoji(for: effective)
        return "\(flag) \(name) (\(effective))"
    }

    private var syncSnapshot: SettingsSyncSnapshot {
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

    private var syncPresentation: SettingsSyncStatusPresentation {
        let status = syncSnapshot.status
        return SettingsSyncStatusPresentation.make(
            isOffline: !networkMonitor.isConnected,
            isSyncingNow: status.isSyncing,
            lastCloudSyncError: status.lastError,
            pendingCloudChangesCount: status.pendingChangesCount,
            lastCloudSyncAt: status.lastSyncAt
        )
    }

    var body: some View {
        ZStack {
            List {
                if visibleSections.contains(.sync) {
                    SettingsSyncSectionView(
                        presentation: syncPresentation,
                        groupName: syncSnapshot.groupName,
                        groupID: syncSnapshot.groupID,
                        onRetry: retrySynchronization,
                        isRetryDisabled: !networkMonitor.isConnected || isRetryingSynchronization
                    )
                }
                if visibleSections.contains(.groups) {
                    SettingsGroupDiscoverySectionView(
                        groupName: syncSnapshot.groupName,
                        groupID: syncSnapshot.groupID
                    )
                }
                if visibleSections.contains(.recovery) {
                    Section {
                        NavigationLink(value: SettingsDestination.collectionRecovery) {
                            Label("Sammlung wiederherstellen", systemImage: "arrow.clockwise.icloud")
                        }
                        .accessibilityIdentifier("settings.recovery")
                    }
                }
                if visibleSections.contains(.display) {
                    SettingsDisplaySectionView()
                }
                if visibleSections.contains(.streaming) {
                    SettingsStreamingSectionView(watchProvidersRegionLabel: watchProvidersRegionLabel)
                }
                if visibleSections.contains(.cache) {
                    SettingsCacheSectionView(
                        isLoadingCacheSize: isLoadingCacheSize,
                        cacheSizeText: cacheSizeText,
                        isClearingCache: isClearingCache,
                        onClearCache: { showClearCacheConfirm = true }
                    )
                }
                if visibleSections.contains(.info) {
                    SettingsInfoSectionView(versionString: versionString)
                }
                if visibleSections.contains(.about) {
                    SettingsAboutSectionView()
                }
            }
            .listStyle(.insetGrouped)
            .overlay {
                if visibleSections.isEmpty {
                    ContentUnavailableView(
                        "Keine Einstellung gefunden",
                        systemImage: "magnifyingglass",
                        description: Text("Versuche zum Beispiel Darstellung, Streaming, Sync oder Cache.")
                    )
                    .accessibilityIdentifier("settings.search.empty")
                }
            }

            if showToast {
                SettingsToastView(message: toastMessage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Einstellungen durchsuchen")
        .animation(.spring(response: 0.35, dampingFraction: 0.9), value: showToast)
        .task { await refreshCacheSize() }
        .alert("Cache löschen?", isPresented: $showClearCacheConfirm) {
            Button("Abbrechen", role: .cancel) {}
            Button("Löschen", role: .destructive) { clearCache() }
        } message: {
            Text("Löscht lokal gespeicherte Bilder und TMDb-Metadaten. Das kann nicht rückgängig gemacht werden.")
        }
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .appShellUITestRefreshControls()
    }

    private func retrySynchronization() {
        guard !isRetryingSynchronization else { return }
        isRetryingSynchronization = true
        let context = movieStore.ratingWriteContext

        Task { @MainActor in
            defer { isRetryingSynchronization = false }
            guard movieStore.ratingWriteContext == context else { return }
            // The app-owned settingsRetry reason restores rating retries and
            // flushes all existing writers once before awaiting the real reads.
            _ = await appRefresh?(.settingsRetry, context)
        }
    }

    private func clearCache() {
        isClearingCache = true

        Task {
            await ImageCacheStore.shared.removeAll()
            await MemberAvatarImageCache.shared.removeAll()
            await TMDbMetadataCacheFileStore().removeAll()
            URLCache.shared.removeAllCachedResponses()

            await refreshCacheSize()

            await MainActor.run {
                isClearingCache = false

                let gen = UINotificationFeedbackGenerator()
                gen.prepare()
                gen.notificationOccurred(.success)

                showToastNow("Cache gelöscht ✅")
            }
        }
    }

    private func refreshCacheSize() async {
        await MainActor.run {
            isLoadingCacheSize = true
        }

        let bytes = SettingsCacheSizeCalculator().totalLocalCacheBytes()

        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        let text = formatter.string(fromByteCount: Int64(bytes))

        await MainActor.run {
            cacheSizeText = text
            isLoadingCacheSize = false
        }
    }

    @MainActor
    private func showToastNow(_ message: String) {
        toastMessage = message
        withAnimation {
            showToast = true
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            withAnimation {
                showToast = false
            }
        }
    }
}
