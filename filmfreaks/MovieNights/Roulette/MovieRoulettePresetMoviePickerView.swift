//
//  MovieRoulettePresetMoviePickerView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

struct MovieRoulettePresetMoviePickerView: View {

    let movies: [Movie]
    @Binding var selectedMovieRefs: [MovieNightMovieRef]

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""
    @StateObject private var filters = MovieSelectionFilterSession()

    private var filteredMovies: [Movie] {
        let sorted = movies.sorted { lhs, rhs in
            let lhsAddedAt = lhs.addedAt ?? .distantPast
            let rhsAddedAt = rhs.addedAt ?? .distantPast
            if lhsAddedAt != rhsAddedAt {
                return lhsAddedAt > rhsAddedAt
            }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }

        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return sorted.filter { movie in
            filters.includes(movie.id) && (trimmedSearch.isEmpty || movie.title.localizedCaseInsensitiveContains(trimmedSearch) ||
            movie.year.localizedCaseInsensitiveContains(trimmedSearch))
        }
    }

    var body: some View {
        let activation = filters.activationRevision
        let decision = filters.revision
        List {
            Section { MovieSelectionFilterControls(session: filters, movies: movies, searchText: searchText) }
            let visibleIDs = Set(filteredMovies.map(\.id))
            let hiddenSelected = selectedMovieRefs.filter { !visibleIDs.contains($0.movieId) }
            if !hiddenSelected.isEmpty {
                Section {
                    Text("\(hiddenSelected.count) ausgewählte Filme sind durch Filter oder Suche ausgeblendet oder nicht mehr im Backlog. Sie bleiben ausgewählt.")
                        .font(.callout)
                    ForEach(hiddenSelected, id: \.movieId) { ref in
                        MovieNightSelectedMovieRowView(movie: ref) {
                            guard filters.canUseSelection(activation: activation) else { return }
                            selectedMovieRefs.removeAll { $0.movieId == ref.movieId }
                        }
                    }
                } header: { Text("Weitere ausgewählte Filme") }
            }
            Section {
                ForEach(filteredMovies, id: \.id) { movie in
                    let movieRef = MovieNightMovieRef(movie: movie)
                    let isSelected = selectedMovieRefs.contains(where: { $0.movieId == movie.id })

                    Button {
                        toggle(movieRef: movieRef, activation: activation, decision: decision)
                    } label: {
                        HStack(spacing: 12) {
                            GoalPosterTileView(movie: movie, size: .init(width: 40, height: 60), cornerRadius: 10)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(movie.title)
                                    .font(.body.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)

                                Text(movie.year)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 10)

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(isSelected ? displaySettings.tintColor : .secondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Filme auswählen")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Backlog durchsuchen")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Fertig") { dismiss() }
            }
        }
        .tint(displaySettings.tintColor)
        .movieSelectionFilterSession(filters, movies: movies)
        .onChange(of: filters.activationRevision) { _, _ in searchText = "" }
    }

    private func toggle(movieRef: MovieNightMovieRef, activation: UUID, decision: UUID) {
        guard filters.canUseSelection(activation: activation) else { return }
        if let index = selectedMovieRefs.firstIndex(where: { $0.movieId == movieRef.movieId }) {
            selectedMovieRefs.remove(at: index)
        } else {
            guard filters.admitCandidate(movieRef.movieId, expectedRevision: decision,
                expectedActivation: activation) else { return }
            selectedMovieRefs.append(movieRef)
            selectedMovieRefs = MovieRoulettePreset.deduplicatedMovieRefs(selectedMovieRefs)
        }
    }
}
