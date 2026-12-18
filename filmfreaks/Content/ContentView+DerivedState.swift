//
//  ContentView+DerivedState.swift
//  filmfreaks
//
//  Extracted from ContentView to keep derived-state refresh logic focused and easier to maintain.
//

internal import SwiftUI

extension MovieLibraryView {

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
            backlogSort: backlogSort,
            backlogTaste: activeBacklogTaste
        )
    }

    @MainActor
    func updateMovieItemsModel() {
        movieItemsModel.update(movieItemsInputs)
    }

}
