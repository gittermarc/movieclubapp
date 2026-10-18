internal import SwiftUI

extension MovieLibraryView {
    /// Compatibility entry points use the same rules as detached snapshots.
    func passesUserFilterForWatched(_ movie: Movie) -> Bool {
        ContentMovieFilterRules.passesPersonFilter(
            movie, isBacklog: false, user: currentPersonFilter,
            members: personalRatingContext.members
        )
    }

    func passesUserFilterForBacklog(_ movie: Movie) -> Bool {
        ContentMovieFilterRules.passesPersonFilter(
            movie, isBacklog: true, user: currentPersonFilter,
            members: personalRatingContext.members
        )
    }

    func passesListSearch(_ movie: Movie, isBacklog: Bool) -> Bool {
        let query = isBacklog ? backlogSearchText : watchedSearchText
        let tokens = movieItemsModel.searchIndex.normalizedTokens(for: query)
        return movieItemsModel.searchIndex.matches(movie: movie, tokens: tokens)
    }
}
