//
//  ContentMoviesListSection.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Wiederverwendbarer Listen-Block für „Gesehen“ und „Backlog“.
///
/// Erwartet bereits gefilterte + sortierte Items mit stabiler Movie-ID.
/// Navigation, Binding und Delete werden gegen die aktuelle Source-Liste aufgelöst.
struct ContentMoviesListSection: View {

    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movieStore: MovieStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let items: [ContentMovieItem]
    @Binding var movies: [Movie]
    let isBacklog: Bool
    let selectedViewStyle: MovieViewStyle
    let query: String
    let draftStore: RatingDraftStore?
    let onRateMovie: (UUID) -> Void
    var onOpenMovie: ((UUID) -> Void)? = nil

    @State private var pendingDelete: MovieDeleteConfirmation?
    @State private var pendingDeleteContext: MovieRatingWriteContext?

    private var isPresentingDeleteAlert: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { newValue in
                if !newValue { pendingDelete = nil }
            }
        )
    }

    var body: some View {
        Group {
            let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)

            if !trimmedQuery.isEmpty && items.isEmpty {
                ContentMovieItemsEmptyView(state: .noMatches)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                ForEach(items) { item in
                    if let movie = sourceMovie(for: item) {
                        rowLayout {
                            movieLink(movie: movie, item: item)

                            ContentMovieRatingAction(
                                movie: movie,
                                compact: selectedViewStyle == .compactList,
                                onRateMovie: onRateMovie
                            )
                        }
                        .id(item.movieId)
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            ContentMovieRatingSwipeAction(movie: movie, onRateMovie: onRateMovie)
                        }
                        .accessibilityElement(children: .contain)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(displaySettings.cardStyle == .cards ? .hidden : .automatic)
                    }
                }
                .onDelete(perform: requestDelete)
            }
        }
        .alert(
            pendingDelete?.alertTitle ?? "Film löschen?",
            isPresented: isPresentingDeleteAlert,
            presenting: pendingDelete
        ) { pending in
            Button("Löschen", role: .destructive) {
                confirmDelete(pending)
            }
            Button("Abbrechen", role: .cancel) {
                pendingDelete = nil
            }
        } message: { pending in
            Text(pending.alertMessage)
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            pendingDelete = nil
            pendingDeleteContext = nil
        }
    }

    @ViewBuilder
    private func movieLink(movie: Movie, item: ContentMovieItem) -> some View {
        Group {
            if let onOpenMovie {
                Button {
                    onOpenMovie(item.movieId)
                } label: {
                    rowLabel(movie: movie, item: item)
                }
            } else {
                NavigationLink {
                    MovieDetailView(movie: movieBinding(for: item), isBacklog: isBacklog, draftStore: draftStore)
                } label: {
                    rowLabel(movie: movie, item: item)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("content.movie.open.\(item.movieId.uuidString)")
    }

    @ViewBuilder
    private func rowLabel(movie: Movie, item: ContentMovieItem) -> some View {
        if selectedViewStyle == .compactList {
            ContentCompactMovieRowView(movie: movie, ownRatingStatus: item.ownRatingStatus)
        } else {
            ContentMovieRowView(movie: movie, ownRatingStatus: item.ownRatingStatus)
        }
    }

    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
    }

    private func sourceMovie(for item: ContentMovieItem) -> Movie? {
        ContentMovieSourceLookup.movie(in: movies, matching: item)
    }

    private func movieBinding(for item: ContentMovieItem) -> Binding<Movie> {
        let context = movieStore.ratingWriteContext
        return Binding(
            get: {
                guard context == movieStore.ratingWriteContext else {
                    return Movie(id: item.movieId, title: "Film nicht verfügbar", year: "")
                }
                return sourceMovie(for: item) ?? Movie(id: item.movieId, title: "Film nicht verfügbar", year: "")
            },
            set: { updatedMovie in
                guard context == movieStore.ratingWriteContext,
                      updatedMovie.id == item.movieId,
                      let sourceIndex = movies.firstIndex(where: { $0.id == item.movieId }) else { return }
                movies[sourceIndex] = updatedMovie
            }
        )
    }

    private func requestDelete(_ indexSet: IndexSet) {
        pendingDeleteContext = movieStore.ratingWriteContext
        pendingDelete = ContentMovieSourceLookup.deleteConfirmation(
            for: indexSet,
            items: items,
            movies: movies,
            isBacklog: isBacklog
        )
    }

    private func confirmDelete(_ pending: MovieDeleteConfirmation) {
        guard pendingDeleteContext == movieStore.ratingWriteContext else {
            pendingDelete = nil
            pendingDeleteContext = nil
            return
        }
        let ids = Set(pending.movieIds)
        movies.removeAll { ids.contains($0.id) }
        pendingDelete = nil
        pendingDeleteContext = nil
    }
}
