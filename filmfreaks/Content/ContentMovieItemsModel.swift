//
//  ContentMovieItemsModel.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

internal import SwiftUI
import Combine

/// Computes the derived movie lists (filtered + searched + sorted) outside
/// of the SwiftUI render path.
///
/// The goal is that `ContentView.body` only reads `watchedItems/backlogItems`
/// instead of rebuilding them via `filter/sort/map` on every re-render.
@MainActor
final class ContentMovieItemsModel: ObservableObject {

    typealias Snapshot = ContentMovieItemsSnapshot
    typealias SnapshotBuilder = @Sendable (Inputs, MovieSearchIndexCache) async -> Snapshot

    struct Inputs: Sendable {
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

        var querySignature: ContentMovieItemsQuerySignature {
            .init(
                watchedMovieCount: watchedMovies.count, backlogMovieCount: backlogMovies.count,
                watchedSearchText: watchedSearchText, backlogSearchText: backlogSearchText,
                filterByUser: filterByUser, sort: sort, backlogSort: backlogSort,
                ratingDisplayMode: ratingDisplayMode,
                showTMDbRatingsInLists: showTMDbRatingsInLists,
                personalContext: personalContext, personalFilter: personalFilter,
                backlogTaste: backlogTaste,
                unversionedInput: backlogTaste?.revision == 0 ? ContentMovieItemsInputSignature(inputs: self) : nil
            )
        }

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

    @Published private(set) var watchedItems: [ContentMovieItem] = []
    @Published private(set) var backlogItems: [ContentMovieItem] = []
    @Published private(set) var watchedEmptyState: ContentMovieItemsEmptyState?
    @Published private(set) var backlogEmptyState: ContentMovieItemsEmptyState?
    @Published private(set) var isBuilding = false
    @Published private(set) var backlogHasEvidence = false

    let searchIndex: MovieSearchIndexCache

    private let snapshotBuilder: SnapshotBuilder

    private var updateTask: Task<Void, Never>?
    private var buildGeneration: Int = 0
    private var lastInputSignature: ContentMovieItemsInputSignature?
    private var appliedPersonalContext: ContentPersonalRatingContext?
    private var appliedPersonalFilter: ContentPersonalRatingFilter?
    private var appliedQuerySignature: ContentMovieItemsQuerySignature?
    private var requestedQuerySignature: ContentMovieItemsQuerySignature?

    init(
        searchIndex: MovieSearchIndexCache = MovieSearchIndexCache(),
        snapshotBuilder: SnapshotBuilder? = nil
    ) {
        self.searchIndex = searchIndex
        self.snapshotBuilder = snapshotBuilder ?? { inputs, searchIndex in
            ContentMovieItemsSnapshotBuilder.build(
                input: .init(
                    watchedMovies: inputs.watchedMovies,
                    backlogMovies: inputs.backlogMovies,
                    watchedSearchText: inputs.watchedSearchText,
                    backlogSearchText: inputs.backlogSearchText,
                    filterByUser: inputs.filterByUser,
                    sort: inputs.sort,
                    ratingDisplayMode: inputs.ratingDisplayMode,
                    showTMDbRatingsInLists: inputs.showTMDbRatingsInLists,
                    personalContext: inputs.personalContext,
                    personalFilter: inputs.personalFilter,
                    backlogSort: inputs.backlogSort,
                    backlogTaste: inputs.backlogTaste
                ),
                searchIndex: searchIndex
            )
        }
    }


    func update(
        watchedMovies: [Movie],
        backlogMovies: [Movie],
        watchedSearchText: String,
        backlogSearchText: String,
        filterByUser: User?,
        sort: MovieSortOption,
        ratingDisplayMode: RatingDisplayMode,
        showTMDbRatingsInLists: Bool,
        personalContext: ContentPersonalRatingContext = .unavailable,
        personalFilter: ContentPersonalRatingFilter = .all,
        backlogSort: MovieSortOption = .addedNewest,
        backlogTaste: ContentBacklogTaste? = nil
    ) {
        update(
            Inputs(
                watchedMovies: watchedMovies,
                backlogMovies: backlogMovies,
                watchedSearchText: watchedSearchText,
                backlogSearchText: backlogSearchText,
                filterByUser: filterByUser,
                sort: sort,
                ratingDisplayMode: ratingDisplayMode,
                showTMDbRatingsInLists: showTMDbRatingsInLists,
                personalContext: personalContext,
                personalFilter: personalFilter,
                backlogSort: backlogSort,
                backlogTaste: backlogTaste
            )
        )
    }

    @discardableResult
    func update(_ inputs: Inputs) -> Bool {
        let query = inputs.querySignature
        let signature = query.unversionedInput ?? ContentMovieItemsInputSignature(inputs: inputs)
        requestedQuerySignature = query
        guard signature != lastInputSignature else {
            // Same facts after a new publication. Bind both a completed
            // result and an in-flight build to that equivalent revision.
            if !isBuilding, appliedQuerySignature != query {
                objectWillChange.send()
                appliedQuerySignature = query
            }
            return false
        }

        lastInputSignature = signature
        if inputs.backlogTaste != nil || appliedQuerySignature?.backlogTaste != nil {
            backlogHasEvidence = false
            backlogItems = []
            backlogEmptyState = .loading
        }
        if appliedPersonalContext != inputs.personalContext || appliedPersonalFilter != inputs.personalFilter {
            watchedItems = []
            backlogItems = []
            watchedEmptyState = .loading
            backlogEmptyState = .loading
        }
        isBuilding = true
        buildGeneration += 1
        let generation = buildGeneration
        let snapshotBuilder = self.snapshotBuilder
        let searchIndex = self.searchIndex

        updateTask?.cancel()
        updateTask = Task { [inputs, generation, snapshotBuilder, searchIndex] in
            guard !Task.isCancelled else { return }

            let snapshot = await Task.detached(priority: .userInitiated) {
                await snapshotBuilder(inputs, searchIndex)
            }.value

            guard !Task.isCancelled else { return }

            await MainActor.run { [weak self] in
                self?.apply(snapshot: snapshot, for: generation, inputs: inputs)
            }
        }

        return true
    }

    /// Views use this before their onChange task runs, so a just-changed
    /// member/group can never render the previous personal labels as current.
    func isCurrent(
        personalContext: ContentPersonalRatingContext,
        personalFilter: ContentPersonalRatingFilter
    ) -> Bool {
        appliedPersonalContext == personalContext && appliedPersonalFilter == personalFilter
    }

    func isCurrent(query: ContentMovieItemsQuerySignature) -> Bool {
        appliedQuerySignature == query
    }

    var hasClubProjection: Bool {
        appliedQuerySignature?.backlogTaste != nil || requestedQuerySignature?.backlogTaste != nil
    }

    func watchedItems(
        for context: ContentPersonalRatingContext, filter: ContentPersonalRatingFilter
    ) -> [ContentMovieItem] {
        isCurrent(personalContext: context, personalFilter: filter) ? watchedItems : []
    }

    func backlogItems(for context: ContentPersonalRatingContext) -> [ContentMovieItem] {
        guard !hasClubProjection, appliedPersonalContext == context else { return [] }
        return backlogItems
    }

    func backlogItems(for inputs: Inputs) -> [ContentMovieItem] {
        if inputs.backlogTaste == nil {
            return backlogItems(for: inputs.personalContext)
        }
        guard !isBuilding, isCurrent(query: inputs.querySignature) else { return [] }
        return backlogItems
    }

    private func apply(snapshot: Snapshot, for generation: Int, inputs: Inputs) {
        guard buildGeneration == generation else { return }
        appliedPersonalContext = inputs.personalContext
        appliedPersonalFilter = inputs.personalFilter
        appliedQuerySignature = requestedQuerySignature
        watchedItems = snapshot.watchedItems
        backlogItems = snapshot.backlogItems
        watchedEmptyState = snapshot.watchedEmptyState
        backlogEmptyState = snapshot.backlogEmptyState
        if backlogHasEvidence != snapshot.backlogHasEvidence {
            backlogHasEvidence = snapshot.backlogHasEvidence
        }
        isBuilding = false
    }
}

