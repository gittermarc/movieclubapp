internal import SwiftUI

/// Two separate read-only summaries. A collection status never confirms group access.
struct SettingsSyncSummaryView: View {
    let presentation: SettingsSyncStatusPresentation
    let pendingChangesCount: Int
    let discovery: GroupDiscoveryPresentation
    let showsSync: Bool
    let showsGroups: Bool

    @EnvironmentObject private var displaySettings: DisplaySettings

    private var spacing: CGFloat { max(4, displaySettings.metrics.cardInnerSpacing / 2) }

    var body: some View {
        Section("iCloud & Gruppen") {
            if showsSync { collectionLink }
            if showsGroups { discoveryLink }
        }
    }

    private var collectionLink: some View {
        NavigationLink(value: SettingsDestination.syncDetails) {
            VStack(alignment: .leading, spacing: spacing) {
                Text("Sammlung & Mitglieder")
                    .font(.subheadline.weight(.semibold))
                Label(presentation.statusText, systemImage: presentation.iconName)
                    .font(.subheadline)
                if pendingChangesCount > 0 {
                    Text("Ausstehende Änderungen: \(presentation.pendingText)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if presentation.errorText != nil {
                    Label("Sync-Problem vorhanden. Details öffnen.", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
                    .font(.subheadline.weight(.semibold))
                Label(discovery.title, systemImage: discovery.systemImage)
                    .font(.subheadline)
                if !discovery.problems.isEmpty {
                    Text("Hinweise zum Gruppenzugriff vorhanden. Details öffnen.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
