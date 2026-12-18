internal import SwiftUI

extension MovieLibraryView {
    func applyingLibraryObservers<Root: View>(to root: Root) -> some View {
        root
            .onAppear { updateMovieItemsModel() }
            .onChange(of: movieStore.libraryRevision) { _, _ in updateMovieItemsModel() }
            .onChange(of: activeBacklogTaste?.profile) { _, _ in updateMovieItemsModel() }
            .onChange(of: watchedSearchText) { _, _ in updateMovieItemsModel() }
            .onChange(of: backlogSearchText) { _, _ in updateMovieItemsModel() }
            .onChange(of: filterByUser) { _, _ in updateMovieItemsModel() }
            .onChange(of: personalRatingFilter) { _, _ in updateMovieItemsModel() }
            .onChange(of: userStore.selectedUser) { _, _ in updateMovieItemsModel() }
            .onChange(of: userStore.users) { _, _ in updateMovieItemsModel() }
            .onChange(of: userStore.currentGroupId) { _, _ in updateMovieItemsModel() }
            .onChange(of: watchedSort) { _, _ in updateMovieItemsModel() }
            .onChange(of: backlogSort) { _, _ in updateMovieItemsModel() }
            .onChange(of: displaySettings.ratingDisplayMode) { _, _ in updateMovieItemsModel() }
            .onChange(of: displaySettings.showTMDbRatingsInLists) { _, _ in updateMovieItemsModel() }
            .onChange(of: movieStore.ratingWriteContext) { _, _ in
                clubOrderContext = nil
                watchedSearchText = ""
                backlogSearchText = ""
                watchedScrollPositionID = nil
                backlogScrollPositionID = nil
                filterByUser = nil
                personalRatingFilter = .all
                listSearchIsFocused = false
                applyNavigationRequest()
                updateMovieItemsModel()
            }
            .onChange(of: navigationRequest, initial: true) { _, _ in
                applyNavigationRequest()
            }
    }

    private func applyNavigationRequest() {
        guard let navigationRequest,
              navigationRequest.id != lastAppliedNavigationRequestID,
              navigationRequest.context == movieStore.ratingWriteContext else { return }
        lastAppliedNavigationRequestID = navigationRequest.id
        switch navigationRequest.purpose {
        case .missingOwnRatings:
            selectedMode = .watched
            watchedSearchText = ""
            watchedScrollPositionID = nil
            filterByUser = nil
            personalRatingFilter = .missingOwnRating
            listSearchIsFocused = false
        }
        updateMovieItemsModel()
    }
}
