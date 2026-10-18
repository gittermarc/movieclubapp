internal import SwiftUI

/// Modal chrome belongs to this wrapper; GoalsView can live in any parent stack.
struct GoalsSheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GoalsView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Fertig") { dismiss() }
                    }
                }
        }
    }
}
