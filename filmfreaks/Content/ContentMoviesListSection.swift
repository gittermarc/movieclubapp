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

    @Binding var pendingDelete: ContentMovieDeleteRequest?

    var body: some View {
        Group {
            let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
            let context = movieStore.ratingWriteContext

            if !trimmedQuery.isEmpty && items.isEmpty {
                ContentMovieItemsEmptyView(state: .noMatches)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                ForEach(items) { item in
                    if let movie = sourceMovie(for: item) {
                        VStack(alignment: .leading, spacing: displaySettings.metrics.cardVerticalSpacing) {
                            rowLayout {
                                movieLink(movie: movie, item: item)

                                ContentMovieRatingAction(
                                    movie: movie,
                                    compact: selectedViewStyle == .compactList,
                                    onRateMovie: onRateMovie
                                )
                                .recommendationFootprint(.rate)
                            }
                            if isBacklog, let reason = item.clubMatch?.reason {
                                ContentBacklogReasonView(
                                    movieID: item.movieId, title: movie.title, reason: reason,
                                    compact: selectedViewStyle == .compactList
                                )
                            }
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
                .onDelete { offsets in
                    requestDelete(offsets, context: context)
                }
            }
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
        .recommendationFootprint(.movieLink)
    }

    @ViewBuilder
    private func rowLabel(movie: Movie, item: ContentMovieItem) -> some View {
        if selectedViewStyle == .compactList {
            ContentCompactMovieRowView(movie: movie, ownRatingStatus: item.ownRatingStatus)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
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

    private func requestDelete(_ indexSet: IndexSet, context: MovieRatingWriteContext) {
        guard context == movieStore.ratingWriteContext else { return }
        guard let confirmation = ContentMovieSourceLookup.deleteConfirmation(
            for: indexSet,
            items: items,
            movies: movies,
            isBacklog: isBacklog
        ) else { return }
        pendingDelete = ContentMovieDeleteRequest(confirmation: confirmation, context: context)
    }
}
