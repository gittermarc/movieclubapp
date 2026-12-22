internal import SwiftUI

struct SettingsSyncSectionView: View {
    @MovieDetailTheme private var theme
    let presentation: SettingsSyncStatusPresentation
    let groupName: String
    let groupID: String?
    var onRetry: (() -> Void)? = nil
    var isRetryDisabled = false

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("Aktuelle Gruppe: \(groupName)")
                    .foregroundStyle(theme.text)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.sync.group")
                if let groupID {
                    Text("Gruppen-ID: \(groupID)")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("settings.sync.groupID")
                }
            }

            SettingsValueRow(title: "Status", value: presentation.statusText, symbol: presentation.iconName)
            SettingsValueRow(title: "Ausstehende Änderungen", value: presentation.pendingText)
            SettingsValueRow(title: "Zuletzt synchronisiert", value: presentation.lastSyncText)

            if let errorText = presentation.errorText {
                Text(errorText)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .accessibilityLabel("Letzter Sync-Fehler: \(errorText)")
                    .accessibilityIdentifier("settings.sync.error")
            }

            if let onRetry {
                Button(action: onRetry) {
                    Label("Jetzt synchronisieren", systemImage: "arrow.triangle.2.circlepath")
                        .frame(minHeight: 44)
                }
                .disabled(isRetryDisabled)
                .accessibilityIdentifier("settings.sync.retry")
            }
        } header: {
            Text("Sammlung & Mitglieder").foregroundStyle(theme.metadata)
        } footer: {
            Text("Synchronisierung von Filmen, Bewertungen und Mitgliedern in der aktuellen Sammlung.")
                .foregroundStyle(theme.metadata)
        }
        .settingsRow()
    }
}

struct SettingsDisplaySectionView: View {
    @MovieDetailTheme private var theme
    var body: some View {
        SettingsSection("Darstellung") {
            NavigationLink(value: SettingsDestination.appearance) {
                Label("Darstellung", systemImage: "paintbrush")
                    .foregroundStyle(theme.text)
            }
            .accessibilityIdentifier("settings.display")

            Text("Passe Farbschema, Akzentfarbe und die Sichtbarkeit einzelner Elemente in den Listen an.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }
}

struct SettingsCollectionExportSectionView: View {
    @MovieDetailTheme private var theme
    var body: some View {
        SettingsSection("Export") {
            NavigationLink(value: SettingsDestination.collectionExport) {
                Label("Sammlung exportieren", systemImage: "doc.text")
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("settings.export")
        }
    }
}

struct SettingsHiddenRecommendationsSectionView: View {
    @MovieDetailTheme private var theme
    var body: some View {
        SettingsSection("Empfehlungen") {
            NavigationLink(value: SettingsDestination.hiddenRecommendations) {
                Label("Ausgeblendete Empfehlungen", systemImage: "eye.slash")
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("settings.hiddenRecommendations")
            .recommendationFootprint(.openSettings)
        }
    }
}

struct SettingsStreamingSectionView: View {
    @MovieDetailTheme private var theme
    let watchProvidersRegionLabel: String

    var body: some View {
        SettingsSection("Streaming") {
            NavigationLink(value: SettingsDestination.streamingRegion) {
                SettingsValueRow(title: "Streaming-Land", value: watchProvidersRegionLabel, symbol: "globe")
            }
            .accessibilityIdentifier("settings.streaming.region")

            NavigationLink(value: SettingsDestination.preferredProviders) {
                Label("Bevorzugte Anbieter", systemImage: "play.tv")
                    .foregroundStyle(theme.text)
            }
            .accessibilityIdentifier("settings.streaming.providers")

            Text("Wähle dein Streaming-Land und deine bevorzugten Anbieter. Deine Auswahl wird auf diesem Gerät pro Land gespeichert und in Filmdetails sowie beim Entdecken hervorgehoben.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }
}

struct SettingsCacheSectionView: View {
    @MovieDetailTheme private var theme
    let isLoadingCacheSize: Bool
    let cacheSizeText: String
    let measurementNote: String?
    let isClearingCache: Bool
    let onRetryMeasurement: () -> Void
    let onClearCache: () -> Void

    var body: some View {
        SettingsSection("Cache") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Bild-/Metadatencache")
                    .foregroundStyle(theme.text)
                HStack {
                    Text(cacheSizeText).foregroundStyle(theme.metadata)
                    if isLoadingCacheSize { ProgressView() }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bild- und Metadatencache: \(cacheSizeText)")

            if let measurementNote {
                Text(measurementNote)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                Button("Größe erneut ermitteln", action: onRetryMeasurement)
                    .disabled(isLoadingCacheSize || isClearingCache)
            }

            Button(role: .destructive, action: onClearCache) {
                HStack {
                    Label("Lokalen Cache löschen", systemImage: "trash")

                    Spacer()

                    if isClearingCache {
                        ProgressView()
                    }
                }
            }
            .disabled(isClearingCache)

            Text("Die Größe umfasst nur Dateien im Bild- und TMDb-Metadatencache, keinen Arbeitsspeicher oder andere Appdaten. Neue Downloads können direkt wieder Speicher belegen. Filme, Bewertungen, Entwürfe, Ausblendungen und Avataroriginale bleiben erhalten.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }
}

struct SettingsInfoSectionView: View {
    @MovieDetailTheme private var theme
    let versionString: String

    var body: some View {
        SettingsSection("Info") {
            SettingsValueRow(title: "Version", value: versionString)

            NavigationLink(value: SettingsDestination.attribution) {
                Label("TMDB: Attribution & Datenschutz", systemImage: "info.circle")
                    .foregroundStyle(theme.text)
            }
            .accessibilityIdentifier("settings.info.attribution")
        }
    }
}
