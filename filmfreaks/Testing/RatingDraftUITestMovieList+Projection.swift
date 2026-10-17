#if DEBUG
internal import SwiftUI

extension RatingDraftUITestMovieList {
    /// The UI fixture exercises the same detached snapshot and identity gate as
    /// ContentView. It never infers submission from drafts or numeric averages.
    var personalContext: ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId, userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser, members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
    }

    var movieItemsInputs: ContentMovieItemsModel.Inputs {
        ContentMovieItemsModel.Inputs(
            watchedMovies: movieStore.movies.filter { !fixture.hidesPrimaryMovie || $0.id != RatingDraftUITestFixture.movieID },
            backlogMovies: movieStore.backlogMovies,
            watchedSearchText: fixture.searchText, backlogSearchText: fixture.searchText,
            filterByUser: fixture.personFilter,
            sort: RatingDraftUITestConfiguration.usesCompactLists
                ? fixture.watchedSort : (fixture.sortsDescending ? .titleZA : .titleAZ),
            ratingDisplayMode: fixture.displaySettings.ratingDisplayMode,
            showTMDbRatingsInLists: fixture.displaySettings.showTMDbRatingsInLists,
            personalContext: personalContext, personalFilter: fixture.personalFilter,
            backlogSort: fixture.backlogSort
        )
    }

    var inputSignature: ContentMovieItemsInputSignature {
        ContentMovieItemsInputSignature(inputs: movieItemsInputs)
    }

    var visibleItems: [ContentMovieItem] {
        fixture.showsBacklog
            ? itemsModel.backlogItems(for: personalContext)
            : itemsModel.watchedItems(for: personalContext, filter: fixture.personalFilter)
    }

    var emptyState: ContentMovieItemsEmptyState? {
        if !itemsModel.isCurrent(personalContext: personalContext, personalFilter: fixture.personalFilter) {
            return .loading
        }
        return fixture.showsBacklog ? itemsModel.backlogEmptyState : itemsModel.watchedEmptyState
    }

    var sourceMovies: Binding<[Movie]> {
        fixture.showsBacklog ? $movieStore.backlogMovies : $movieStore.movies
    }

    func removeMovie(_ movieId: UUID) {
        sourceMovies.wrappedValue.removeAll { $0.id == movieId }
    }
}
#endif
