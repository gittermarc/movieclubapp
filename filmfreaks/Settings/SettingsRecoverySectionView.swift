internal import SwiftUI

/// Shared by the sync details and the explicit recovery search result.
struct SettingsRecoverySectionView: View {
    var body: some View {
        Section {
            NavigationLink(value: SettingsDestination.collectionRecovery) {
                Label("Sammlung wiederherstellen", systemImage: "arrow.clockwise.icloud")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("settings.recovery")
        } header: {
            Text("Wiederherstellung")
        } footer: {
            Text("Öffnet die Vorschau zur Wiederherstellung der aktuellen Sammlung.")
        }
    }
}
