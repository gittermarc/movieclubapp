internal import SwiftUI

/// Existing modal entry point. Embedded content uses TimelineView directly.
struct TimelineSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var displaySettings: DisplaySettings
    private var reader = AppearancePaletteReader()

    var body: some View {
        NavigationStack {
            TimelineView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Fertig") { dismiss() }
                            .tint(reader.palette(for: displaySettings).accent)
                    }
                }
        }
    }
}
