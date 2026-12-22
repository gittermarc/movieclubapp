import Foundation
internal import SwiftUI

/// A destination in the existing detail navigation stack, never another sheet.
struct MovieNightEditMoviePicker: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightEditFormModel
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @StateObject private var filters = MovieSelectionFilterSession.forNightPicker()
    @StateObject private var recommendations = MovieNightRecommendationSession()

    var body: some View {
        let snapshot = MovieNightEditPickerSnapshot(model: model, filters: filters, search: search)
        let result = recommendations.result(for: snapshot.request)
        let choices = snapshot.rows(using: result)
        let revision = recommendations.revision
        List {
            Section {
                MovieSelectionFilterControls(session: filters, movies: snapshot.sourceMovies, searchText: search)
                MovieNightRecommendationControls(session: recommendations, request: snapshot.request, result: result)
            }
            .movieNightRow()
            if let selected = model.selectedMovie, !choices.contains(where: { $0.id == selected.movieId }) {
                Text("\(selected.title) bleibt ausgewählt und wird durch Filter oder Suche ausgeblendet oder ist nicht mehr im Backlog verfügbar.")
                    .font(.callout)
                    .movieNightRow()
            }
            Button {
                guard recommendations.revision == revision, snapshot.select(nil, search: search) else { return }
                dismiss()
            } label: {
                Label("Film entfernen / ohne Film", systemImage: "xmark.circle").frame(minHeight: 44)
            }
            .disabled(!snapshot.canSelect)
            .movieNightRow()
            .recommendationFootprint(.remove)
            ForEach(choices) { movie in
                VStack(alignment: .leading, spacing: 4) {
                    MovieNightBacklogMovieRow(movie: movie, isSelected: model.selectedMovie?.movieId == movie.id) {
                        guard recommendations.revision == revision,
                              snapshot.select(movie.id, search: search) else { return }
                        dismiss()
                    }
                    .disabled(!snapshot.canSelect)
                    .accessibilityIdentifier("movieNight.edit.movie.\(movie.id.uuidString.lowercased())")
                    .recommendationFootprint(.candidate)
                    MovieNightRecommendationNote(id: movie.id, result: result,
                        unknown: snapshot.request.key.unknown.contains(movie.id))
                }
                .movieNightRow()
            }
            if choices.isEmpty { Text("Keine passenden Backlog-Filme").foregroundStyle(theme.metadata).movieNightRow() }
            if !model.isCurrent { Text(model.currentIssue ?? MovieNightPlanningError.invalidContext.localizedDescription).movieNightRow() }
        }
        .movieNightList()
        .appSectionReadableWidth(maximum: 760)
        .navigationTitle("Film auswählen")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Titel oder Jahr suchen")
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        .movieSelectionFilterSession(filters, movies: snapshot.sourceMovies)
        .modifier(MovieNightRecommendationBinding(session: recommendations, request: snapshot.request) {
            MovieNightEditPickerSnapshot(model: model, filters: filters, search: search).request
        })
        .onChange(of: filters.activationRevision) { _, _ in
            search = ""
            recommendations.isEnabled = false
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
extension MovieNightEditMoviePicker {
    init(probing model: MovieNightEditFormModel, filters: MovieSelectionFilterSession,
         session: MovieNightRecommendationSession) {
        self.init(model: model)
        _filters = StateObject(wrappedValue: filters)
        _recommendations = StateObject(wrappedValue: session)
    }
}
#endif
