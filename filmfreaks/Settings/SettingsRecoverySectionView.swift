internal import SwiftUI

/// Shared by the sync details and the explicit recovery search result.
struct SettingsRecoverySectionView: View {
    @MovieDetailTheme private var theme
    var body: some View {
        Section {
            NavigationLink(value: SettingsDestination.collectionRecovery) {
                Label("Sammlung wiederherstellen", systemImage: "arrow.clockwise.icloud")
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("settings.recovery")
        } header: {
            Text("Wiederherstellung").foregroundStyle(theme.metadata)
        } footer: {
            Text("Öffnet die Vorschau zur Wiederherstellung der aktuellen Sammlung.")
                .foregroundStyle(theme.metadata)
        }
        .settingsRow()
    }
}
