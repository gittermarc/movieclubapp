internal import SwiftUI

struct SettingsSyncSectionView: View {
    let presentation: SettingsSyncStatusPresentation
    let groupName: String
    let groupID: String?
    var onRetry: (() -> Void)? = nil
    var isRetryDisabled = false

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("Aktuelle Gruppe: \(groupName)")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.sync.group")
                if let groupID {
                    Text("Gruppen-ID: \(groupID)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("settings.sync.groupID")
                }
            }

            HStack {
                Label("Status", systemImage: presentation.iconName)
                Spacer()
                Text(presentation.statusText)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Ausstehende Änderungen")
                Spacer()
                Text(presentation.pendingText)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Zuletzt synchronisiert")
                Spacer()
                Text(presentation.lastSyncText)
                    .foregroundStyle(.secondary)
            }

            if let errorText = presentation.errorText {
                Text(errorText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .accessibilityLabel("Letzter Sync-Fehler: \(errorText)")
                    .accessibilityIdentifier("settings.sync.error")
            }

            if let onRetry {
                Button(action: onRetry) {
                    Label("Jetzt synchronisieren", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(isRetryDisabled)
                .accessibilityIdentifier("settings.sync.retry")
            }
        } header: {
            Text("Sammlung & Mitglieder")
        } footer: {
            Text("Synchronisierung von Filmen, Bewertungen und Mitgliedern in der aktuellen Sammlung.")
        }
    }
}

struct SettingsDisplaySectionView: View {
    var body: some View {
        Section("Darstellung") {
            NavigationLink(value: SettingsDestination.appearance) {
                Label("Darstellung", systemImage: "paintbrush")
            }
            .accessibilityIdentifier("settings.display")

            Text("Passe Farbschema, Akzentfarbe und die Sichtbarkeit einzelner Elemente in den Listen an.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

struct SettingsCollectionExportSectionView: View {
    var body: some View {
        Section("Export") {
            NavigationLink(value: SettingsDestination.collectionExport) {
                Label("Sammlung exportieren", systemImage: "doc.text")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("settings.export")
        }
    }
}

struct SettingsHiddenRecommendationsSectionView: View {
    var body: some View {
        Section("Empfehlungen") {
            NavigationLink(value: SettingsDestination.hiddenRecommendations) {
                Label("Ausgeblendete Empfehlungen", systemImage: "eye.slash")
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
    let watchProvidersRegionLabel: String

    var body: some View {
        Section("Streaming") {
            NavigationLink(value: SettingsDestination.streamingRegion) {
                HStack {
                    Label("Streaming-Land", systemImage: "globe")
                    Spacer()
                    Text(watchProvidersRegionLabel)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                }
            }
            .accessibilityIdentifier("settings.streaming.region")

            NavigationLink(value: SettingsDestination.preferredProviders) {
                Label("Bevorzugte Anbieter", systemImage: "play.tv")
            }
            .accessibilityIdentifier("settings.streaming.providers")

            Text("Wähle dein Streaming-Land und deine bevorzugten Anbieter. Deine Auswahl wird auf diesem Gerät pro Land gespeichert und in Filmdetails sowie beim Entdecken hervorgehoben.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

struct SettingsCacheSectionView: View {
    let isLoadingCacheSize: Bool
    let cacheSizeText: String
    let measurementNote: String?
    let isClearingCache: Bool
    let onRetryMeasurement: () -> Void
    let onClearCache: () -> Void

    var body: some View {
        Section("Cache") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Bild-/Metadatencache")
                HStack {
                    Text(cacheSizeText).foregroundStyle(.secondary)
                    if isLoadingCacheSize { ProgressView() }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bild- und Metadatencache: \(cacheSizeText)")

            if let measurementNote {
                Text(measurementNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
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
                .foregroundStyle(.secondary)
        }
    }
}

struct SettingsInfoSectionView: View {
    let versionString: String

    var body: some View {
        Section("Info") {
            HStack {
                Text("Version")
                Spacer()
                Text(versionString)
                    .foregroundStyle(.secondary)
            }

            NavigationLink(value: SettingsDestination.attribution) {
                Label("TMDB: Attribution & Datenschutz", systemImage: "info.circle")
            }
            .accessibilityIdentifier("settings.info.attribution")
        }
    }
}

struct SettingsToastView: View {
    let message: String

    var body: some View {
        VStack {
            Spacer()

            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                Text(message)
                    .font(.callout)
                    .lineLimit(2)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(radius: 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
        }
    }
}
