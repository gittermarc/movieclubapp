//
//  StatsView+Genres.swift
//  filmfreaks
//
//  Genre interaction + sheets for StatsView.
//

internal import SwiftUI

extension StatsView {

    // MARK: - Genre Interaction

    func genreChipTapped(_ genre: String, context: MovieRatingWriteContext) {
        guard movieStore.ratingWriteContext == context,
              moviesByGenreRaw.contains(where: { $0.genre == genre }) else { return }
        selectedGenreDrilldown = StatsScopedSelection(value: genre, context: context)
    }

    @ViewBuilder
    func genreMoviesSheet(for genre: String) -> some View {
        NavigationStack {
            List {
                let movies = filteredMovies.filter { movie in
                    (movie.genres ?? []).contains(where: { $0.lowercased() == genre.lowercased() })
                }

                if movies.isEmpty {
                    Text("Keine Filme für „\(genre)“ im aktuellen Filter.")
                        .foregroundStyle(statsTheme.metadata)
                        .listRowBackground(statsTheme.listRow)
                } else {
                    ForEach(movies) { movie in
                        movieRow(movie, titleIdentifier: "stats.drilldown.genre.title.\(movie.id.uuidString)")
                            .accessibilityElement(children: .contain)
                            .listRowBackground(statsTheme.listRow)
                    }
                }
            }
            .modifier(MovieDetailForm())
            .navigationTitle(genre)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { selectedGenreDrilldown = nil }
                }
            }
        }
    }
}
