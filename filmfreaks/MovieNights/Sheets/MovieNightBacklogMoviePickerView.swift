//
//  MovieNightBacklogMoviePickerView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

internal import SwiftUI

/// Full-screen backlog picker (search + quick select).
struct MovieNightBacklogMoviePickerView: View {
    @MovieNightTheme private var theme
    let title: String
    let movies: [Movie]
    @Binding var selection: MovieNightMovieRef?

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss

    @State private var searchText: String = ""
    @StateObject private var filters = MovieSelectionFilterSession()

    private var selectedId: UUID? { selection?.movieId }

    private var filteredMovies: [Movie] {
        let base = movies.sorted { lhs, rhs in
            let la = lhs.addedAt ?? .distantPast
            let ra = rhs.addedAt ?? .distantPast
            if la != ra { return la > ra }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }

        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return base.filter { movie in
            filters.includes(movie.id) && (q.isEmpty || movie.title.localizedCaseInsensitiveContains(q) ||
            movie.year.localizedCaseInsensitiveContains(q))
        }
    }

    var body: some View {
        let activation = filters.activationRevision
        let decision = filters.revision
        List {
            Section { MovieSelectionFilterControls(session: filters, movies: movies, searchText: searchText) }
                .movieNightRow()
            if let selection, !filteredMovies.contains(where: { $0.id == selection.movieId }) {
                Section("Aktuelle Auswahl") {
                    Text("\(selection.title) bleibt ausgewählt und wird durch Filter oder Suche ausgeblendet.")
                        .font(.callout)
                }
                .movieNightRow()
            }
            if selection != nil {
                Section {
                    Button {
                        guard filters.canUseSelection(activation: activation) else { return }
                        selection = nil
                        dismiss()
                    } label: {
                        Label("Kein Film auswählen", systemImage: "xmark.circle")
                    }
                }
                .movieNightRow()
            }

            Section {
                ForEach(filteredMovies, id: \.id) { movie in
                    MovieNightBacklogMovieRow(
                        movie: movie,
                        isSelected: selectedId == movie.id
                    ) {
                        guard filters.admitCandidate(movie.id, expectedRevision: decision,
                            expectedActivation: activation) else { return }
                        selection = MovieNightMovieRef(movie: movie)
                        dismiss()
                    }
                }
            }
            .movieNightRow()
        }
        .movieNightList(displaySettings)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Backlog durchsuchen")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Fertig") { dismiss() }
            }
        }
        .tint(theme.palette?.accent ?? displaySettings.tintColor)
        .movieSelectionFilterSession(filters, movies: movies)
        .onChange(of: filters.activationRevision) { _, _ in searchText = "" }
    }
}

struct MovieNightBacklogMovieRow: View {
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    let movie: Movie
    let isSelected: Bool
    var multipleChoiceTint: Color? = nil
    let onTap: () -> Void

    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    var body: some View {
        Button {
            onTap()
        } label: {
            layout {
                GoalPosterTileView(movie: movie, size: .init(width: 40, height: 60), cornerRadius: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(movie.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(movie.year)
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                }

                if !textSize.isAccessibilitySize { Spacer(minLength: 10) }

                if let multipleChoiceTint {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(isSelected ? (theme.palette?.accent ?? multipleChoiceTint) : theme.metadata)
                        .accessibilityHidden(true)
                } else if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.palette?.accent ?? .secondary)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isSelected ? "Ausgewählt" : "Nicht ausgewählt")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var selection: MovieNightMovieRef? = nil
    let movies = [
        Movie(title: "Arrival", year: "2016", posterPath: nil),
        Movie(title: "Dune", year: "2021", posterPath: nil)
    ]

    NavigationStack {
        MovieNightBacklogMoviePickerView(title: "Backlog", movies: movies, selection: $selection)
            .environmentObject(DisplaySettings())
            .environmentObject(MovieStore.preview())
            .environmentObject(UserStore.preview())
    }
}
