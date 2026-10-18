//
//  ContentView+MovieItems.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

extension MovieLibraryView {

    // MARK: - List/Grid Items (gefiltert + sortiert)

    /// Grid: Gesehen
    var watchedGridItems: [ContentMovieItem] {
        movieItemsModel.watchedItems(for: personalRatingContext, filter: personalRatingFilter)
    }

    /// Grid: Backlog
    var backlogGridItems: [ContentMovieItem] { movieItemsModel.backlogItems(for: personalRatingContext) }

    /// Liste: Gesehen
    var watchedListItems: [ContentMovieItem] { watchedGridItems }

    /// Liste: Backlog
    var backlogListItems: [ContentMovieItem] { backlogGridItems }

    var selectedModeResultCount: Int? {
        if selectedMode == .watched && personalRatingFilter == .missingOwnRating
            && !personalRatingContext.isAvailable { return nil }
        return selectedMode == .watched ? watchedListItems.count : backlogListItems.count
    }
}
