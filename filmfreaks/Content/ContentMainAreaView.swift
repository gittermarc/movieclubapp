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
    let displayScore: (Movie) -> Double?
    let draftStore: RatingDraftStore?
    let onRateMovie: (UUID) -> Void

    let onRefresh: () async -> Void
    let onOpenSearch: () -> Void
    let onOpenUsers: () -> Void
    let onOpenGroupSettings: () -> Void

    private var g: DisplaySettings.PosterGridMetrics { displaySettings.posterGridMetrics }

    @State private var pendingGridDelete: MovieDeleteConfirmation?

    private var isPresentingGridDeleteAlert: Binding<Bool> {
        Binding(
            get: { pendingGridDelete != nil },
            set: { newValue in
                if !newValue { pendingGridDelete = nil }
            }
        )
    }

    var body: some View {
        Group {
            if hasAnyMoviesInCurrentGroup {
                switch selectedViewStyle {
                case .posterGrid:
                    ScrollView {
                        switch selectedMode {
                        case .watched:
                            posterGrid(items: watchedGridItems, isBacklog: false)
                        case .backlog:
                            posterGrid(items: backlogGridItems, isBacklog: true)
                        }
                    }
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
                                displayScore: displayScore,
                                draftStore: draftStore,
                                onRateMovie: onRateMovie
                            )
                        case .backlog:
                            ContentMoviesListSection(
                                items: backlogListItems,
                                movies: $movieStore.backlogMovies,
                                isBacklog: true,
                                selectedViewStyle: selectedViewStyle,
                                query: backlogSearchText,
                                displayScore: displayScore,
                                draftStore: draftStore,
                                onRateMovie: onRateMovie
                            )
                        }
                    }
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
                .refreshable {
                    await onRefresh()
                }
            }
        }
        .alert(
            pendingGridDelete?.alertTitle ?? "Film löschen?",
            isPresented: isPresentingGridDeleteAlert,
            presenting: pendingGridDelete
        ) { pending in
            Button("Löschen", role: .destructive) {
                confirmGridDelete(pending)
            }
            Button("Abbrechen", role: .cancel) {
                pendingGridDelete = nil
            }
        } message: { pending in
            Text(pending.alertMessage)
        }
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

    // MARK: - Empty State

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "popcorn")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Noch keine Filme in dieser Gruppe")
                .font(.headline)

            Text("Suche nach einem Film auf TMDb und füge ihn deiner „Gesehen“-Liste oder deinem Backlog hinzu.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button {
                onOpenSearch()
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Film suchen")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            HStack(spacing: 12) {
                Button {
                    onOpenUsers()
                } label: {
                    HStack {
                        Image(systemName: "person.3")
                        Text("Mitglieder hinzufügen")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    onOpenGroupSettings()
                } label: {
                    HStack {
                        Image(systemName: "person.3.sequence")
                        Text("Gruppen verwalten")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Grid (Cover-Only)

    @ViewBuilder
    private func posterGrid(items: [ContentMovieItem], isBacklog: Bool) -> some View {
        let query = (isBacklog ? backlogSearchText : watchedSearchText)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if items.isEmpty {
            if !query.isEmpty {
                VStack(spacing: 12) {
                    ContentUnavailableView(
                        "Keine Treffer",
                        systemImage: "magnifyingglass",
                        description: Text("Passe den Suchbegriff an oder lösche ihn.")
                    )

                    Button("Suche zurücksetzen") {
                        if isBacklog {
                            backlogSearchText = ""
                        } else {
                            watchedSearchText = ""
                        }
                        listSearchIsFocused = false
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 32)
                .padding(.horizontal)
            } else {
                ContentUnavailableView(
                    "Keine Filme",
                    systemImage: "film",
                    description: Text("In dieser Ansicht gibt's gerade nichts anzuzeigen.")
                )
                .padding(.top, 32)
                .padding(.horizontal)
            }
        } else {
            let columns = [GridItem(.adaptive(minimum: g.minColumnWidth), spacing: g.spacing)]

            LazyVGrid(columns: columns, spacing: g.spacing) {
                ForEach(items) { item in
                    if let movie = sourceMovie(for: item, isBacklog: isBacklog) {
                        ContentPosterGridMovieLink(
                            movie: movie,
                            source: movieBinding(for: item, isBacklog: isBacklog),
                            isBacklog: isBacklog,
                            draftStore: draftStore,
                            onRateMovie: onRateMovie,
                            onDeleteMovie: {
                                requestGridDelete(movie: movie, isBacklog: isBacklog)
                            }
                        )
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)
            .padding(.bottom, 18)
        }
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
        Binding(
            get: {
                sourceMovie(for: item, isBacklog: isBacklog) ?? item.movie
            },
            set: { updatedMovie in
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

    private func requestGridDelete(movie: Movie, isBacklog: Bool) {
        pendingGridDelete = MovieDeleteConfirmation(
            movieIds: [movie.id],
            movieTitles: [movie.title],
            isBacklog: isBacklog
        )
    }

    private func confirmGridDelete(_ pending: MovieDeleteConfirmation) {
        let ids = Set(pending.movieIds)
        if pending.isBacklog {
            movieStore.backlogMovies.removeAll { ids.contains($0.id) }
        } else {
            movieStore.movies.removeAll { ids.contains($0.id) }
        }
        pendingGridDelete = nil
    }
}
