internal import SwiftUI

extension MovieLibraryView {
    func libraryContent(surface: AppearancePalette?) -> some View {
        let context = movieStore.ratingWriteContext
        let inputs = movieItemsInputs
        let items = visibleMovieItems(for: inputs)
        let current = movieItemsModel.isCurrent(query: inputs.querySignature) && !movieItemsModel.isBuilding
        let waitingForClub = !current && (inputs.backlogTaste != nil || movieItemsModel.hasClubProjection)
        let backlogStatus = current && inputs.backlogTaste != nil ? movieItemsModel.backlogHasEvidence : nil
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
                activeListResultCount: items.count,
                isResultCountCurrent: current,
                clubOrder: clubOrderBinding,
                surfacePalette: surface,
                fontPreference: displaySettings.fontDesign
            )

            ContentMainAreaView(
                hasAnyMoviesInCurrentGroup: hasAnyMoviesInCurrentGroup,
                selectedMode: $selectedMode,
                selectedViewStyle: selectedViewStyle,
                watchedListItems: items.watched,
                backlogListItems: items.backlog,
                watchedGridItems: items.watched,
                backlogGridItems: items.backlog,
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
                scrollPositionID: activeScrollPositionID(holdingBacklog: waitingForClub),
                scrollToTopRequestID: lastAppliedNavigationRequestID,
                isContentCurrent: current,
                watchedEmptyState: watchedListEmptyState,
                backlogEmptyState: waitingForClub ? .loading : backlogListEmptyState,
                backlogHasEvidence: backlogStatus,
                keepsBacklogHost: waitingForClub || inputs.backlogTaste != nil,
                hasPersonFilter: currentPersonFilter != nil,
                personalRatingFilter: personalRatingFilter,
                onClearPersonFilter: { filterByUser = nil },
                onClearPersonalFilter: { personalRatingFilter = .all }
            )
        }
    }
}
