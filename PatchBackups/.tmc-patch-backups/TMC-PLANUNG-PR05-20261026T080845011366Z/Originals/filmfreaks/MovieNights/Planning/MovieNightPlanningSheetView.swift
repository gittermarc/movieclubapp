internal import SwiftUI

/// Presentation wrapper for existing sheet entries. Planning content owns its
/// section title and feature actions; only this wrapper owns sheet dismissal.
struct MovieNightPlanningSheetView: View {
    @Environment(\.dismiss) private var dismiss

    let initialSection: MovieNightPlanningSection

    init(initialSection: MovieNightPlanningSection = .defaultSection) {
        self.initialSection = initialSection
    }

    var body: some View {
        NavigationStack {
            MovieNightPlanningView(initialSection: initialSection)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Fertig") { dismiss() }
                    }
                }
        }
    }
}
