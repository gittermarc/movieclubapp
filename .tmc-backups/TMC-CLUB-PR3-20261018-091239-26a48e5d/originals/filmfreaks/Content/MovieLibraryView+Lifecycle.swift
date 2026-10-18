internal import SwiftUI

extension MovieLibraryView {
    func applyingLibraryObservers<Root: View>(to root: Root) -> some View {
        root
            .onAppear { updateMovieItemsModel() }
            .onChange(of: movieStore.movies) { _, _ in updateMovieItemsModel() }
            .onChange(of: movieStore.backlogMovies) { _, _ in updateMovieItemsModel() }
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
                personalRatingFilter = .all
                updateMovieItemsModel()
            }
    }
}
