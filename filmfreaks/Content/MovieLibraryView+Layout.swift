internal import SwiftUI

extension MovieLibraryView {
    var libraryContent: some View {
        let context = movieStore.ratingWriteContext
        return VStack(spacing: 0) {
            ContentHeaderView(
                activeListTotalCount: selectedModeTotalCount,
                selectedMode: $selectedMode,
                onModeChanged: {
                    listSearchIsFocused = false
                },
                metrics: displaySettings.metrics,
                selectedSort: activeSort,
                filterByUser: $filterByUser,
                users: userStore.users,
                filterLabelText: filterLabelText,
                filterHintText: filterHintText,
                viewStyleRaw: $viewStyleRaw,
                selectedViewStyle: selectedViewStyle,
                isConnected: networkMonitor.isConnected,
                isSyncing: syncStatus.isSyncing,
                pendingChangesCount: syncStatus.pendingChangesCount,
                lastError: syncStatus.lastError,
                personalRatingFilter: $personalRatingFilter,
                activeSearchText: activeListSearchText,
                activeListResultCount: selectedModeResultCount,
                isResultCountCurrent: movieItemsModel.isCurrent(query: movieItemsInputs.querySignature) && !movieItemsModel.isBuilding
            )

            ContentMainAreaView(
                hasAnyMoviesInCurrentGroup: hasAnyMoviesInCurrentGroup,
                selectedMode: $selectedMode,
                selectedViewStyle: selectedViewStyle,
                watchedListItems: watchedListItems,
                backlogListItems: backlogListItems,
                watchedGridItems: watchedGridItems,
                backlogGridItems: backlogGridItems,
                watchedSearchText: $watchedSearchText,
                backlogSearchText: $backlogSearchText,
                shouldShowListSearchBar: shouldShowListSearchBar,
                listSearchPlaceholder: listSearchPlaceholder,
                activeListSearchText: activeListSearchText,
                listSearchIsFocused: $listSearchIsFocused,
                metrics: displaySettings.metrics,
                draftStore: draftStore,
                onRateMovie: { movieId in
                    onAction(.rate(MovieRatingFlowRequest(
                        movieId: movieId,
                        writeContext: context,
                        entry: .ownRating
                    )))
                },
                onRefresh: onRefresh,
                onOpenSearch: { onAction(.search) },
                onOpenUsers: { onAction(.members) },
                onOpenGroupSettings: { onAction(.groups) },
                onOpenMovie: onOpenMovie.map { open in
                    { movieID in
                        open(AppMovieSelection(movieID: movieID, context: context))
                    }
                },
                scrollPositionID: activeScrollPositionID,
                scrollToTopRequestID: lastAppliedNavigationRequestID,
                isContentCurrent: movieItemsModel.isCurrent(query: movieItemsInputs.querySignature) && !movieItemsModel.isBuilding,
                watchedEmptyState: watchedListEmptyState,
                backlogEmptyState: backlogListEmptyState,
                hasPersonFilter: currentPersonFilter != nil,
                personalRatingFilter: personalRatingFilter,
                onClearPersonFilter: { filterByUser = nil },
                onClearPersonalFilter: { personalRatingFilter = .all }
            )
        }
    }
}
