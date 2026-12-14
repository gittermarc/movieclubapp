internal import SwiftUI

/// Presentation wrapper for existing sheet entries. Planning content owns its
/// section title and feature actions; only this wrapper owns sheet dismissal.
struct MovieNightPlanningSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appRatingHandoff) private var inheritedHandoff
    @StateObject private var localHandoff = AppRatingHandoffCoordinator()

    private var handoff: AppRatingHandoffCoordinator { inheritedHandoff ?? localHandoff }

    let initialSection: MovieNightPlanningSection

    init(initialSection: MovieNightPlanningSection = .defaultSection) {
        self.initialSection = initialSection
    }

    var body: some View {
        NavigationStack {
            MovieNightPlanningView(initialSection: initialSection)
                .environment(\.appShellContextAction, nil)
                .environment(\.appRatingHandoff, handoff)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Fertig") { handoff.request { dismiss() } }
                    }
                }
        }
    }
}
