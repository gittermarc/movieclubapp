internal import SwiftUI

/// The shell supplies its existing owners. Standalone dashboard/layout hosts
/// keep their ordinary rating projection without constructing any draft store.
nonisolated struct ClubRatingDraftSource: Sendable {
    let catalog: RatingDraftCatalogModel
    let movieStore: MovieStore
}

private nonisolated struct ClubRatingDraftSourceKey: EnvironmentKey {
    static let defaultValue: ClubRatingDraftSource? = nil
}

extension EnvironmentValues {
    var clubRatingDraftSource: ClubRatingDraftSource? {
        get { self[ClubRatingDraftSourceKey.self] }
        set { self[ClubRatingDraftSourceKey.self] = newValue }
    }
}

struct ClubHomeDraftTasksView: View {
    let home: ClubHomeSnapshot
    let open: (ClubHomeAction) -> Void
    @ObservedObject var drafts: RatingDraftCatalogModel
    @ObservedObject var movieStore: MovieStore

    var body: some View {
        let catalog = drafts.snapshot
        let presentation = ClubRatingDraftPresentation.project(home: home, catalog: catalog, movies: movieStore.movies)
        if presentation.status != .loaded || !presentation.rows.isEmpty {
            ClubHomeDraftsView(home: home, catalog: catalog, presentation: presentation)
            ClubHomeDivider()
        }
        ClubHomeRatingsView(snapshot: home, open: open,
            missingPreview: presentation.missingPreview, draftMissingCount: presentation.missingDraftCount,
            hasSubmittedDraftChanges: presentation.resumable.contains { $0.isSubmittedChange })
    }
}
