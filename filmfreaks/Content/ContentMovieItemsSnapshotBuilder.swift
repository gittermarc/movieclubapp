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
    let backlogHasEvidence: Bool

    init(
        watchedItems: [ContentMovieItem], backlogItems: [ContentMovieItem],
        watchedEmptyState: ContentMovieItemsEmptyState? = nil,
        backlogEmptyState: ContentMovieItemsEmptyState? = nil,
        backlogHasEvidence: Bool = false
    ) {
        self.watchedItems = watchedItems
        self.backlogItems = backlogItems
        self.watchedEmptyState = watchedEmptyState
        self.backlogEmptyState = backlogEmptyState
        self.backlogHasEvidence = backlogHasEvidence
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
        let backlogSort: MovieSortOption
        let ratingDisplayMode: RatingDisplayMode
        let showTMDbRatingsInLists: Bool
        let personalContext: ContentPersonalRatingContext
        let personalFilter: ContentPersonalRatingFilter
        let backlogTaste: ContentBacklogTaste?

        init(
            watchedMovies: [Movie], backlogMovies: [Movie], watchedSearchText: String,
            backlogSearchText: String, filterByUser: User?, sort: MovieSortOption,
            ratingDisplayMode: RatingDisplayMode, showTMDbRatingsInLists: Bool,
            personalContext: ContentPersonalRatingContext = .unavailable,
            personalFilter: ContentPersonalRatingFilter = .all,
            backlogSort: MovieSortOption = .addedNewest,
            backlogTaste: ContentBacklogTaste? = nil
        ) {
            self.watchedMovies = watchedMovies
            self.backlogMovies = backlogMovies
            self.watchedSearchText = watchedSearchText
            self.backlogSearchText = backlogSearchText
            self.filterByUser = filterByUser
            self.sort = sort
            self.backlogSort = backlogSort
            self.backlogTaste = backlogTaste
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
            sort: input.backlogSort,
            ratingDisplayMode: input.ratingDisplayMode,
            showTMDbRatingsInLists: input.showTMDbRatingsInLists,
            personalContext: input.personalContext,
            personalFilter: input.personalFilter,
            searchIndex: searchIndex
        )
        let ranking = input.backlogTaste.map { taste in
            MovieBacklogRanking.make(
                source: taste.source(watched: input.watchedMovies, backlog: input.backlogMovies,
                                     context: input.personalContext),
                backlog: input.backlogMovies, watched: input.watchedMovies, ordered: backlog.items
            )
        }
        return ContentMovieItemsSnapshot(
            watchedItems: watched.items, backlogItems: ranking?.items ?? backlog.items,
            watchedEmptyState: watched.emptyState, backlogEmptyState: backlog.emptyState,
            backlogHasEvidence: ranking?.hasEvidence ?? false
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
            ContentMovieSortRules.isOrderedBefore(
                lhs.movie,
                rhs.movie,
                mode: isBacklog ? .backlog : .watched,
                sort: sort,
                ratingDisplayMode: ratingDisplayMode,
                showTMDbRatingsInLists: showTMDbRatingsInLists
            )
        }

        return (sorted, nil)
    }

}
