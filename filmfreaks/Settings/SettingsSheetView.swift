internal import SwiftUI

/// Compatibility for the independent ContentView; the main shell owns a tab.
struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView(host: .compatibility)
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination, host: .compatibility)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Schließen") { dismiss() }
                    }
                }
        }
    }
}
