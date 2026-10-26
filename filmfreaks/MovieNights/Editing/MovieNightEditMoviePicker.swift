import Foundation
internal import SwiftUI

/// A destination in the existing detail navigation stack, never another sheet.
struct MovieNightEditMoviePicker: View {
    @ObservedObject var model: MovieNightEditFormModel
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @StateObject private var filters = MovieSelectionFilterSession()

    private var choices: [Movie] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.choices.filter { filters.includes($0.id) && (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) || $0.year.localizedCaseInsensitiveContains(query)) }
    }

    var body: some View {
        let activation = filters.activationRevision
        let decision = filters.revision
        List {
            Section { MovieSelectionFilterControls(session: filters, movies: model.choices, searchText: search) }
            if let selected = model.selectedMovie, !choices.contains(where: { $0.id == selected.movieId }) {
                Text("\(selected.title) bleibt ausgewählt und wird durch Filter oder Suche ausgeblendet oder ist nicht mehr im Backlog verfügbar.")
                    .font(.callout)
            }
            Button {
                guard filters.canUseSelection(activation: activation) else { return }
                model.select(nil)
                dismiss()
            } label: {
                Label("Film entfernen / ohne Film", systemImage: "xmark.circle").frame(minHeight: 44)
            }
            .disabled(!model.canEdit)
            ForEach(choices) { movie in
                MovieNightBacklogMovieRow(movie: movie, isSelected: model.selectedMovie?.movieId == movie.id) {
                    guard model.canEdit, model.choices.contains(where: { $0.id == movie.id }),
                          filters.admitCandidate(movie.id, expectedRevision: decision,
                            expectedActivation: activation) else { return }
                    model.select(MovieNightMovieRef(movie: movie))
                    dismiss()
                }
                .disabled(!model.canEdit)
                .accessibilityIdentifier("movieNight.edit.movie.\(movie.id.uuidString.lowercased())")
            }
            if choices.isEmpty { Text("Keine passenden Backlog-Filme").foregroundStyle(.secondary) }
            if !model.isCurrent { Text(model.currentIssue ?? MovieNightPlanningError.invalidContext.localizedDescription) }
        }
        .appSectionReadableWidth(maximum: 760)
        .navigationTitle("Film auswählen")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Titel oder Jahr suchen")
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        .movieSelectionFilterSession(filters, movies: model.choices)
        .onChange(of: filters.activationRevision) { _, _ in search = "" }
    }
}
