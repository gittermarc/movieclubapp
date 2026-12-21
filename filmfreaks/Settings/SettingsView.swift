//
//  SettingsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 02.01.26.
//

internal import SwiftUI

struct SettingsView: View {
    let host: SettingsHost

    @EnvironmentObject private var displaySettings: DisplaySettings

    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    private var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    @State private var showClearCacheConfirm = false
    @StateObject private var cacheState = SettingsCacheViewModel.forCurrentRuntime()

    @State private var showToast = false
    @State private var toastMessage: String = ""
    @State private var toastRequest = UUID()
    @State private var searchText = ""

    private var visibleSections: Set<SettingsSearchSection> {
        Set(host.sections(matching: searchText))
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

    var body: some View {
        ZStack {
            List {
                if visibleSections.contains(.display) {
                    SettingsDisplaySectionView()
                }
                if visibleSections.contains(.hiddenRecommendations) {
                    SettingsHiddenRecommendationsSectionView()
                }
                if visibleSections.contains(.streaming) {
                    SettingsStreamingSectionView(watchProvidersRegionLabel: watchProvidersRegionLabel)
                }
                if visibleSections.contains(.collectionExport) {
                    SettingsCollectionExportSectionView()
                }
                if visibleSections.contains(.sync) || visibleSections.contains(.groups) {
                    SettingsSyncContentView(style: .summary,
                        showsSync: visibleSections.contains(.sync),
                        showsGroups: visibleSections.contains(.groups))
                }
                if SettingsSearchSection.isFiltering(searchText), visibleSections.contains(.recovery) {
                    SettingsRecoverySectionView()
                }
                if visibleSections.contains(.cache) {
                    SettingsCacheSectionView(
                        isLoadingCacheSize: cacheState.isLoading,
                        cacheSizeText: cacheState.sizeText,
                        measurementNote: cacheState.measurementNote,
                        isClearingCache: cacheState.isClearing,
                        onRetryMeasurement: { cacheState.refresh() },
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
                        description: Text("Versuche zum Beispiel Darstellung, Empfehlungen, Streaming, Sync oder Cache.")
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
        .onAppear { cacheState.appear() }
        .onDisappear {
            cacheState.disappear()
            showClearCacheConfirm = false
            toastRequest = UUID()
            showToast = false
        }
        .onChange(of: cacheState.clearCompletion) { _, completion in
            guard completion != nil else { return }
            showToastNow("Bereinigung ausgeführt. Cachegröße wird neu ermittelt.")
        }
        .alert("Cache löschen?", isPresented: $showClearCacheConfirm) {
            Button("Abbrechen", role: .cancel) {}
            Button("Löschen", role: .destructive) { cacheState.clear() }
        } message: {
            Text("Bereinigt lokal gespeicherte Bilder und TMDb-Metadaten. Diese können bei Bedarf erneut geladen werden. Filme, Bewertungen, Entwürfe, Ausblendungen und Avataroriginale bleiben erhalten.")
        }
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .appShellUITestRefreshControls()
    }

    @MainActor
    private func showToastNow(_ message: String) {
        let request = UUID()
        toastRequest = request
        toastMessage = message
        withAnimation {
            showToast = true
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard toastRequest == request else { return }
            withAnimation {
                showToast = false
            }
        }
    }
}
