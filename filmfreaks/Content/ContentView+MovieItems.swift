//
//  ContentView+MovieItems.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

extension MovieLibraryView {

    // Both styles and the header use the very same snapshot.
    func visibleMovieItems(for inputs: ContentMovieItemsModel.Inputs)
        -> (watched: [ContentMovieItem], backlog: [ContentMovieItem], count: Int?) {
        let watched = movieItemsModel.watchedItems(for: inputs.personalContext, filter: inputs.personalFilter)
        let backlog = movieItemsModel.backlogItems(for: inputs)
        if selectedMode == .backlog { return (watched, backlog, backlog.count) }
        let unavailable = inputs.personalFilter == .missingOwnRating && !inputs.personalContext.isAvailable
        return (watched, backlog, unavailable ? nil : watched.count)
    }
}
