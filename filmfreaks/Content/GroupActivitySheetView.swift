internal import SwiftUI

/// Keeps the modal entry independent from the embeddable activity feed.
struct GroupActivitySheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GroupActivityListView()
                .modifier(MovieDetailBar())
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Fertig") { dismiss() }
                    }
                }
        }
        .modifier(MovieDetailAppearance())
    }
}
