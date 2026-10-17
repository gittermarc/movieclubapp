#if DEBUG
internal import SwiftUI

extension RatingDraftUITestMovieList {
    /// The compact-list opt-in deliberately mounts the complete production list
    /// area, including adaptive poster columns, search and ID-based alerts.
    var productionMovieCollection: some View {
        ContentMainAreaView(
            hasAnyMoviesInCurrentGroup: !movieStore.movies.isEmpty || !movieStore.backlogMovies.isEmpty,
            selectedMode: Binding(get: { fixture.showsBacklog ? .backlog : .watched },
                                  set: { fixture.showsBacklog = $0 == .backlog }),
            selectedViewStyle: viewStyle,
            watchedListItems: itemsModel.watchedItems(for: personalContext, filter: fixture.personalFilter),
            backlogListItems: itemsModel.backlogItems(for: personalContext),
            watchedGridItems: itemsModel.watchedItems(for: personalContext, filter: fixture.personalFilter),
            backlogGridItems: itemsModel.backlogItems(for: personalContext),
            watchedSearchText: $fixture.searchText, backlogSearchText: $fixture.searchText,
            shouldShowListSearchBar: true, listSearchPlaceholder: "Filme durchsuchen",
            activeListSearchText: $fixture.searchText, listSearchIsFocused: $listSearchIsFocused,
            metrics: fixture.displaySettings.metrics, draftStore: fixture.draftStore,
            onRateMovie: openRating, onRefresh: {}, onOpenSearch: {},
            onOpenUsers: { fixture.showsMemberPicker = true },
            onOpenGroupSettings: { fixture.showsGroupPicker = true },
            watchedEmptyState: currentEmptyState(isBacklog: false),
            backlogEmptyState: currentEmptyState(isBacklog: true),
            hasPersonFilter: fixture.personFilter != nil, personalRatingFilter: fixture.personalFilter,
            onClearPersonFilter: { fixture.filterByUser = nil },
            onClearPersonalFilter: { fixture.personalFilter = .all }
        )
    }

    private func currentEmptyState(isBacklog: Bool) -> ContentMovieItemsEmptyState? {
        guard itemsModel.isCurrent(personalContext: personalContext, personalFilter: fixture.personalFilter) else { return .loading }
        return isBacklog ? itemsModel.backlogEmptyState : itemsModel.watchedEmptyState
    }
}
#endif
