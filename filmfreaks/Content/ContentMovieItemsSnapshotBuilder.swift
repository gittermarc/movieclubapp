//
//  ContentMovieItemsSnapshotBuilder.swift
//  filmfreaks
//
//  Created on 08.04.26.
//

import Foundation

nonisolated struct ContentMovieItemsSnapshot: Sendable {
    let watchedItems: [ContentMovieItem]
    let backlogItems: [ContentMovieItem]
    let watchedEmptyState: ContentMovieItemsEmptyState?
    let backlogEmptyState: ContentMovieItemsEmptyState?

    init(
        watchedItems: [ContentMovieItem], backlogItems: [ContentMovieItem],
        watchedEmptyState: ContentMovieItemsEmptyState? = nil,
        backlogEmptyState: ContentMovieItemsEmptyState? = nil
    ) {
        self.watchedItems = watchedItems
        self.backlogItems = backlogItems
        self.watchedEmptyState = watchedEmptyState
        self.backlogEmptyState = backlogEmptyState
    }
}

nonisolated enum ContentMovieItemsSnapshotBuilder {

    nonisolated struct Input: Sendable {
        let watchedMovies: [Movie]
        let backlogMovies: [Movie]
        let watchedSearchText: String
        let backlogSearchText: String
        let filterByUser: User?
        let sort: MovieSortOption
        let ratingDisplayMode: RatingDisplayMode
        let showTMDbRatingsInLists: Bool
        let personalContext: ContentPersonalRatingContext
        let personalFilter: ContentPersonalRatingFilter

        init(
            watchedMovies: [Movie], backlogMovies: [Movie], watchedSearchText: String,
            backlogSearchText: String, filterByUser: User?, sort: MovieSortOption,
            ratingDisplayMode: RatingDisplayMode, showTMDbRatingsInLists: Bool,
            personalContext: ContentPersonalRatingContext = .unavailable,
            personalFilter: ContentPersonalRatingFilter = .all
        ) {
            self.watchedMovies = watchedMovies
            self.backlogMovies = backlogMovies
            self.watchedSearchText = watchedSearchText
            self.backlogSearchText = backlogSearchText
            self.filterByUser = filterByUser
            self.sort = sort
            self.ratingDisplayMode = ratingDisplayMode
            self.showTMDbRatingsInLists = showTMDbRatingsInLists
            self.personalContext = personalContext
            self.personalFilter = personalFilter
        }
    }

    static func build(
        input: Input,
        searchIndex: MovieSearchIndexCache
    ) -> ContentMovieItemsSnapshot {
        let watchedTokens = searchIndex.normalizedTokens(for: input.watchedSearchText)
        let backlogTokens = searchIndex.normalizedTokens(for: input.backlogSearchText)

        let watched = buildItems(
            from: input.watchedMovies,
            isBacklog: false,
            filterByUser: input.filterByUser,
            tokens: watchedTokens,
            sort: input.sort,
            ratingDisplayMode: input.ratingDisplayMode,
            showTMDbRatingsInLists: input.showTMDbRatingsInLists,
            personalContext: input.personalContext,
            personalFilter: input.personalFilter,
            searchIndex: searchIndex
        )
        let backlog = buildItems(
            from: input.backlogMovies,
            isBacklog: true,
            filterByUser: input.filterByUser,
            tokens: backlogTokens,
            sort: input.sort,
            ratingDisplayMode: input.ratingDisplayMode,
            showTMDbRatingsInLists: input.showTMDbRatingsInLists,
            personalContext: input.personalContext,
            personalFilter: input.personalFilter,
            searchIndex: searchIndex
        )
        return ContentMovieItemsSnapshot(
            watchedItems: watched.items, backlogItems: backlog.items,
            watchedEmptyState: watched.emptyState, backlogEmptyState: backlog.emptyState
        )
    }

    private static func buildItems(
        from movies: [Movie],
        isBacklog: Bool,
        filterByUser: User?,
        tokens: [String],
        sort: MovieSortOption,
        ratingDisplayMode: RatingDisplayMode,
        showTMDbRatingsInLists: Bool,
        personalContext: ContentPersonalRatingContext,
        personalFilter: ContentPersonalRatingFilter,
        searchIndex: MovieSearchIndexCache
    ) -> (items: [ContentMovieItem], emptyState: ContentMovieItemsEmptyState?) {
        if !isBacklog && personalFilter == .missingOwnRating && !personalContext.isAvailable {
            return ([], .needsMember)
        }
        guard !movies.isEmpty else { return ([], .emptySource) }
        let candidates = movies.filter { movie in
            ContentMovieFilterRules.passesPersonFilter(
                movie, isBacklog: isBacklog, user: filterByUser,
                members: personalContext.members
            ) && searchIndex.matches(movie: movie, tokens: tokens)
        }.map { movie in
            ContentMovieItem(
                movie: movie,
                ownRatingStatus: isBacklog ? .unavailable : personalContext.status(in: movie)
            )
        }
        guard !candidates.isEmpty else { return ([], .noMatches) }
        let filtered = candidates.filter {
            ContentMovieFilterRules.passesPersonalFilter(
                status: $0.ownRatingStatus, filter: personalFilter, isBacklog: isBacklog
            )
        }
        if filtered.isEmpty {
            let allSubmitted = candidates.allSatisfy { $0.ownRatingStatus == .submitted }
            let onlyPersonalFilter = filterByUser == nil && tokens.isEmpty
            return ([], allSubmitted && onlyPersonalFilter ? .noMissingOwnRatings : .noMatches)
        }

        let sorted = filtered.sorted { lhs, rhs in
            sortIsOrderedBefore(
                lhs.movie,
                rhs.movie,
                isBacklog: isBacklog,
                sort: sort,
                ratingDisplayMode: ratingDisplayMode,
                showTMDbRatingsInLists: showTMDbRatingsInLists
            )
        }

        return (sorted, nil)
    }

    private static func displayScore(
        for movie: Movie,
        mode: RatingDisplayMode,
        showTMDbRatingsInLists: Bool
    ) -> Double? {
        if showTMDbRatingsInLists {
            return movie.displayAverage(for: mode)
        } else {
            return movie.groupAverage(for: mode)
        }
    }

    private static func sortIsOrderedBefore(
        _ lhs: Movie,
        _ rhs: Movie,
        isBacklog: Bool,
        sort: MovieSortOption,
        ratingDisplayMode: RatingDisplayMode,
        showTMDbRatingsInLists: Bool
    ) -> Bool {
        switch sort {
        case .titleAZ:
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending

        case .titleZA:
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedDescending

        case .ratingHigh:
            let l = displayScore(for: lhs, mode: ratingDisplayMode, showTMDbRatingsInLists: showTMDbRatingsInLists) ?? -Double.infinity
            let r = displayScore(for: rhs, mode: ratingDisplayMode, showTMDbRatingsInLists: showTMDbRatingsInLists) ?? -Double.infinity
            return l > r

        case .ratingLow:
            let l = displayScore(for: lhs, mode: ratingDisplayMode, showTMDbRatingsInLists: showTMDbRatingsInLists) ?? Double.infinity
            let r = displayScore(for: rhs, mode: ratingDisplayMode, showTMDbRatingsInLists: showTMDbRatingsInLists) ?? Double.infinity
            return l < r

        case .dateNewest:
            if isBacklog {
                return lhs.year > rhs.year
            } else {
                let l = lhs.watchedDate ?? .distantPast
                let r = rhs.watchedDate ?? .distantPast
                return l > r
            }

        case .dateOldest:
            if isBacklog {
                return lhs.year < rhs.year
            } else {
                let l = lhs.watchedDate ?? .distantFuture
                let r = rhs.watchedDate ?? .distantFuture
                return l < r
            }
        }
    }

}
