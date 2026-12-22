internal import SwiftUI

/// Local, live group sources only. Reuses the poster pipeline; no search service.
struct MovieNightCompletionMoviePicker: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightCompletionFormModel
    @EnvironmentObject private var movieStore: MovieStore
    @State private var query = ""
    let onSelect: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Gesehen und Backlog durchsuchen", text: $query)
                .movieNightField()
                .accessibilityIdentifier("movieNight.completion.search")
            movieSection("Gesehen", isBacklog: false)
            movieSection("Backlog", isBacklog: true)
        }
        .disabled(!model.canEdit)
    }

    private func movieSection(_ title: String, isBacklog: Bool) -> some View {
        let movies = model.choices(isBacklog: isBacklog).filter { movie in
            query.isEmpty || movie.title.localizedCaseInsensitiveContains(query) || movie.year.contains(query)
        }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            if movies.isEmpty { Text("Keine passenden Filme").foregroundStyle(theme.metadata) }
            ForEach(movies) { movie in
                Button {
                    model.select(.movie(movie.id))
                    onSelect()
                } label: {
                    MovieNightCompletionMovieRow(movie: MovieNightMovieRef(movie: movie))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("movieNight.completion.choose.\(movie.id.uuidString)")
            }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in onSelect() }
    }
}
