internal import SwiftUI

/// Two separate read-only summaries. A collection status never confirms group access.
struct SettingsSyncSummaryView: View {
    @MovieDetailTheme private var theme
    let presentation: SettingsSyncStatusPresentation
    let pendingChangesCount: Int
    let discovery: GroupDiscoveryPresentation
    let showsSync: Bool
    let showsGroups: Bool

    @EnvironmentObject private var displaySettings: DisplaySettings

    private var spacing: CGFloat { max(4, displaySettings.metrics.cardInnerSpacing / 2) }

    var body: some View {
        SettingsSection("iCloud & Gruppen") {
            if showsSync { collectionLink }
            if showsGroups { discoveryLink }
        }
    }

    private var collectionLink: some View {
        NavigationLink(value: SettingsDestination.syncDetails) {
            VStack(alignment: .leading, spacing: spacing) {
                Text("Sammlung & Mitglieder")
                    .foregroundStyle(theme.text)
                    .font(.subheadline.weight(.semibold))
                Label(presentation.statusText, systemImage: presentation.iconName)
                    .foregroundStyle(theme.text)
                    .font(.subheadline)
                if pendingChangesCount > 0 {
                    Text("Ausstehende Änderungen: \(presentation.pendingText)")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                }
                if presentation.errorText != nil {
                    Label("Sync-Problem vorhanden. Details öffnen.", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .accessibilityHint("Öffnet den Status der Filme, Bewertungen und Mitglieder mit vollständigen Fehlertexten und Wiederherstellung.")
        .accessibilityIdentifier("settings.sync.details")
    }

    private var discoveryLink: some View {
        NavigationLink(value: SettingsDestination.syncDetails) {
            VStack(alignment: .leading, spacing: spacing) {
                Text("Gruppenprüfung")
                    .foregroundStyle(theme.text)
                    .font(.subheadline.weight(.semibold))
                Label(discovery.title, systemImage: discovery.systemImage)
                    .foregroundStyle(theme.text)
                    .font(.subheadline)
                if !discovery.problems.isEmpty {
                    Text("Hinweise zum Gruppenzugriff vorhanden. Details öffnen.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .accessibilityHint("Öffnet die getrennte Prüfung der eigenen und geteilten iCloud-Gruppen.")
        .accessibilityIdentifier("settings.discovery.details")
    }
}
