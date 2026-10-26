//
//  ContentView+DerivedState.swift
//  filmfreaks
//
//  Extracted from ContentView to keep derived-state refresh logic focused and easier to maintain.
//

internal import SwiftUI

extension ContentView {

    // MARK: - Derived-State Refresh

    var movieItemsInputs: ContentMovieItemsModel.Inputs {
        .init(
            watchedMovies: movieStore.movies,
            backlogMovies: movieStore.backlogMovies,
            watchedSearchText: watchedSearchText,
            backlogSearchText: backlogSearchText,
            filterByUser: currentPersonFilter,
            sort: watchedSort,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            showTMDbRatingsInLists: displaySettings.showTMDbRatingsInLists,
            personalContext: personalRatingContext,
            personalFilter: personalRatingFilter,
            backlogSort: backlogSort
        )
    }

    @MainActor
    func updateMovieItemsModel() {
        movieItemsModel.update(movieItemsInputs)
    }

    @MainActor
    func updateActivityPreviewModel() {
        activityPreviewModel.update(
            movieStore: movieStore,
            movieNightStore: movieNightStore,
            currentGroupId: currentGroupId,
            ratingDisplayMode: displaySettings.ratingDisplayMode
        )
    }
}
