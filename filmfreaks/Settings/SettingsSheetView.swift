internal import SwiftUI

/// Compatibility for the independent ContentView; the main shell owns a tab.
struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView()
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Schließen") { dismiss() }
                    }
                }
        }
    }
}
