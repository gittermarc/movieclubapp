//
//  ContentMainAreaView.swift
//  filmfreaks
//
//  Extracted from ContentView.swift to keep the main file smaller and easier to maintain.
//

internal import SwiftUI

struct ContentMainAreaView: View {

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let hasAnyMoviesInCurrentGroup: Bool

    @Binding var selectedMode: MovieListMode
    let selectedViewStyle: MovieViewStyle

    let watchedListItems: [ContentMovieItem]
    let backlogListItems: [ContentMovieItem]
    let watchedGridItems: [ContentMovieItem]
    let backlogGridItems: [ContentMovieItem]

    @Binding var watchedSearchText: String
    @Binding var backlogSearchText: String

    let shouldShowListSearchBar: Bool
    let listSearchPlaceholder: String
    let activeListSearchText: Binding<String>
    @FocusState.Binding var listSearchIsFocused: Bool

    let metrics: DisplaySettings.LayoutMetrics
    let draftStore: RatingDraftStore?
    let onRateMovie: (UUID) -> Void

    let onRefresh: () async -> Void
    let onOpenSearch: () -> Void
    let onOpenUsers: () -> Void
    let onOpenGroupSettings: () -> Void
    var onOpenMovie: ((UUID) -> Void)? = nil
    var scrollPositionID: Binding<UUID?> = .constant(nil)
    var scrollToTopRequestID: UUID? = nil
    var isContentCurrent: Bool = true
    var watchedEmptyState: ContentMovieItemsEmptyState? = nil
    var backlogEmptyState: ContentMovieItemsEmptyState? = nil
    var backlogHasEvidence: Bool? = nil
    var keepsBacklogHost: Bool = false
    var hasPersonFilter: Bool = false
    var personalRatingFilter: ContentPersonalRatingFilter = .all
    var onClearPersonFilter: () -> Void = {}
    var onClearPersonalFilter: () -> Void = {}

    private var g: DisplaySettings.PosterGridMetrics { displaySettings.posterGridMetrics }

    @State private var pendingDelete: ContentMovieDeleteRequest?
    @State private var completedScrollToTopRequestID: UUID?

    var body: some View {
        ScrollViewReader { scrollProxy in
            mainArea
                .onChange(of: scrollToTopRequestID, initial: true) { _, requestID in
                    guard requestID != nil else { return }
                    scrollToLibraryStart(using: scrollProxy)
                }
                .onChange(of: isContentCurrent) { _, _ in scrollToLibraryStart(using: scrollProxy) }
        }
        .modifier(ContentMovieDeleteAlert(pending: $pendingDelete))
    }

    private var mainArea: some View {
        Group {
            // While typing, show the transient state inside the same host.
            // Replacing a List would also unmount the focused search field.
            if activeEmptyState == nil || (selectedMode == .backlog && keepsBacklogHost) {
                switch selectedViewStyle {
                case .posterGrid:
                    ScrollView {
                        switch selectedMode {
                        case .watched:
                            posterGrid(items: watchedGridItems, isBacklog: false)
                        case .backlog:
                            if activeEmptyState != nil {
                                emptyStateView.padding()
                            } else {
                                if let backlogHasEvidence {
                                    ContentBacklogHeading(hasEvidence: backlogHasEvidence)
                                        .padding(.horizontal)
                                }
                                posterGrid(items: backlogGridItems, isBacklog: true)
                            }
                        }
                    }
                    .accessibilityIdentifier("content.movies.scroll")
                    .scrollPosition(id: scrollPositionID, anchor: .top)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        bottomSearchBar
                    }
                    .refreshable {
                        await onRefresh()
                    }

                case .cards, .compactList:
                    List {
                        switch selectedMode {
                        case .watched:
                            ContentMoviesListSection(
                                items: watchedListItems,
                                movies: $movieStore.movies,
                                isBacklog: false,
                                selectedViewStyle: selectedViewStyle,
                                query: watchedSearchText,
                                draftStore: draftStore,
                                onRateMovie: onRateMovie,
                                onOpenMovie: onOpenMovie,
                                pendingDelete: $pendingDelete
                            )
                        case .backlog:
                            if activeEmptyState != nil {
                                emptyStateView
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            } else {
                                if let backlogHasEvidence {
                                    ContentBacklogHeading(hasEvidence: backlogHasEvidence)
                                        .listRowBackground(Color.clear)
                                        .listRowSeparator(.hidden)
                                }
                                ContentMoviesListSection(
                                    items: backlogListItems,
                                    movies: $movieStore.backlogMovies,
                                    isBacklog: true,
                                    selectedViewStyle: selectedViewStyle,
                                    query: backlogSearchText,
                                    draftStore: draftStore,
                                    onRateMovie: onRateMovie,
                                    onOpenMovie: onOpenMovie,
                                    pendingDelete: $pendingDelete
                                )
                            }
                        }
                    }
                    .accessibilityIdentifier("content.movies.scroll")
                    .scrollPosition(id: scrollPositionID, anchor: .top)
                    .scrollContentBackground(.hidden)
                    .listStyle(.plain)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        bottomSearchBar
                    }
                    .refreshable {
                        await onRefresh()
                    }
                }
            } else {
                // Empty State: trotzdem pull-to-refresh ermöglichen
                ScrollView {
                    emptyStateView
                        .padding(.horizontal, 24)
                        .padding(.top, 32)
                    Spacer(minLength: 0)
                }
                .accessibilityIdentifier("content.movies.scroll")
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    bottomSearchBar
                }
                .refreshable {
                    await onRefresh()
                }
            }
        }
    }

    private func scrollToLibraryStart(using proxy: ScrollViewProxy) {
        guard let requestID = scrollToTopRequestID,
              requestID != completedScrollToTopRequestID,
              selectedMode == .watched, isContentCurrent else { return }
        completedScrollToTopRequestID = requestID
        let firstID = selectedViewStyle == .posterGrid
            ? watchedGridItems.first?.movieId : watchedListItems.first?.movieId
        if let firstID { proxy.scrollTo(firstID, anchor: .top) }
    }

    @ViewBuilder
    private var bottomSearchBar: some View {
        if shouldShowListSearchBar {
            InListSearchBar(
                placeholder: listSearchPlaceholder,
                text: activeListSearchText,
                isFocused: $listSearchIsFocused,
                metrics: metrics
            )
        }
    }

    // MARK: - Shared empty state

    private var activeEmptyState: ContentMovieItemsEmptyState? {
        let provided = selectedMode == .watched ? watchedEmptyState : backlogEmptyState
        if let provided { return provided }
        let source = selectedMode == .watched ? movieStore.movies : movieStore.backlogMovies
        if !hasAnyMoviesInCurrentGroup || source.isEmpty { return .emptySource }
        let items = selectedMode == .watched ? watchedListItems : backlogListItems
        return items.isEmpty ? .noMatches : nil
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if let state = activeEmptyState {
            ContentMovieItemsEmptyView(
                state: state,
                isBacklog: selectedMode == .backlog,
                hasSearch: !activeListSearchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                hasPersonFilter: hasPersonFilter,
                hasPersonalFilter: selectedMode == .watched && personalRatingFilter == .missingOwnRating,
                onClearSearch: {
                    activeListSearchText.wrappedValue = ""
                    listSearchIsFocused = false
                },
                onClearPersonFilter: onClearPersonFilter,
                onClearPersonalFilter: onClearPersonalFilter,
                onSelectMember: onOpenUsers,
                onFindMovie: onOpenSearch
            )
        }
    }

    // MARK: - Grid

    private func posterGrid(items: [ContentMovieItem], isBacklog: Bool) -> some View {
        let context = movieStore.ratingWriteContext
        let minimum = dynamicTypeSize.isAccessibilitySize ? max(200, g.minColumnWidth) : g.minColumnWidth
        let columns = [GridItem(.adaptive(minimum: minimum), spacing: g.spacing, alignment: .top)]

        return LazyVGrid(columns: columns, spacing: g.spacing) {
            ForEach(items) { item in
                if let movie = sourceMovie(for: item, isBacklog: isBacklog) {
                    ContentPosterGridMovieLink(
                        movie: movie,
                        source: movieBinding(for: item, isBacklog: isBacklog),
                        isBacklog: isBacklog,
                        draftStore: draftStore,
                        onRateMovie: onRateMovie,
                        onDeleteMovie: {
                            requestGridDelete(movie: movie, isBacklog: isBacklog, context: context)
                        },
                        ownRatingStatus: item.ownRatingStatus,
                        onOpenMovie: onOpenMovie,
                        clubReason: isBacklog ? item.clubMatch?.reason : nil
                    )
                    .id(item.movieId)
                }
            }
        }
        .scrollTargetLayout()
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 18)
    }

    private func sourceMovie(
        for item: ContentMovieItem,
        isBacklog: Bool
    ) -> Movie? {
        if isBacklog {
            return ContentMovieSourceLookup.movie(in: movieStore.backlogMovies, matching: item)
        }
        return ContentMovieSourceLookup.movie(in: movieStore.movies, matching: item)
    }

    private func movieBinding(
        for item: ContentMovieItem,
        isBacklog: Bool
    ) -> Binding<Movie> {
        let context = movieStore.ratingWriteContext
        return Binding(
            get: {
                guard context == movieStore.ratingWriteContext else {
                    return Movie(id: item.movieId, title: "Film nicht verfügbar", year: "")
                }
                return sourceMovie(for: item, isBacklog: isBacklog)
                    ?? Movie(id: item.movieId, title: "Film nicht verfügbar", year: "")
            },
            set: { updatedMovie in
                guard context == movieStore.ratingWriteContext, updatedMovie.id == item.movieId else { return }
                if isBacklog {
                    guard let sourceIndex = movieStore.backlogMovies.firstIndex(where: { $0.id == item.movieId }) else { return }
                    movieStore.backlogMovies[sourceIndex] = updatedMovie
                } else {
                    guard let sourceIndex = movieStore.movies.firstIndex(where: { $0.id == item.movieId }) else { return }
                    movieStore.movies[sourceIndex] = updatedMovie
                }
            }
        )
    }

    // MARK: - Deletion confirmation (Grid)

    private func requestGridDelete(movie: Movie, isBacklog: Bool, context: MovieRatingWriteContext) {
        guard context == movieStore.ratingWriteContext else { return }
        let confirmation = MovieDeleteConfirmation(
            movieIds: [movie.id],
            movieTitles: [movie.title],
            isBacklog: isBacklog
        )
        pendingDelete = ContentMovieDeleteRequest(confirmation: confirmation, context: context)
    }
}
