#if DEBUG
internal import SwiftUI

@MainActor
struct MovieDetailUITestDestination: View {
    let route: MovieDetailUITestRoute
    @ObservedObject var fixture: RatingDraftUITestFixture
    @ObservedObject var inspector: MovieDetailUITestInspector
    @StateObject private var coordinator: MovieMetadataLoadCoordinator
    private let gate: MovieDetailUITestLoadGate

    init(route: MovieDetailUITestRoute, fixture: RatingDraftUITestFixture, inspector: MovieDetailUITestInspector) {
        self.route = route
        self.fixture = fixture
        self.inspector = inspector
        let gate = MovieDetailUITestLoadGate()
        self.gate = gate
        _coordinator = StateObject(wrappedValue: MovieDetailUITestMetadata.coordinator(gate: gate))
    }

    var body: some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Ausgangszustand sichern") { inspector.capture(fixture) }
                            .disabled(coordinator.isLoadingDetails)
                            .accessibilityIdentifier("movie.detail.fixture.capture")
                        Button("Inhalt vergleichen") { inspector.compare(fixture) }
                            .disabled(coordinator.isLoadingDetails)
                            .accessibilityIdentifier("movie.detail.fixture.compare")
                        Button("Metadaten freigeben") { Task { await gate.release() } }
                            .accessibilityIdentifier("movie.detail.fixture.releaseMetadata")
                    } label: {
                        Image(systemName: "checkmark.shield")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Datenkontrolle")
                    .accessibilityValue(inspector.report)
                    .accessibilityIdentifier("movie.detail.fixture.inspector")
                }
            }
    }

    @ViewBuilder private var content: some View {
        if route == .search {
            SearchResultDetailView(
                result: TMDbMovieResult(
                    id: MovieDetailUITestMetadata.searchID,
                    title: MovieDetailUITestMetadata.title,
                    release_date: RatingDraftUITestConfiguration.usesMissingMetadata ? nil : "2027-10-17",
                    vote_average: RatingDraftUITestConfiguration.usesMissingMetadata ? 0 : 7.8,
                    poster_path: nil
                ),
                existingWatched: fixture.movieStore.movies,
                existingBacklog: fixture.movieStore.backlogMovies,
                isInitiallyInWatched: searchIsMember(of: fixture.movieStore.movies),
                isInitiallyInBacklog: searchIsMember(of: fixture.movieStore.backlogMovies),
                onAddToWatched: { fixture.movieStore.movies.append($0) },
                onAddToBacklog: { fixture.movieStore.backlogMovies.append($0) },
                loadCoordinator: coordinator
            )
        } else {
            MovieDetailView(
                movie: movieBinding,
                isBacklog: route == .backlog,
                draftStore: fixture.draftStore,
                uiDefaults: RatingDraftUITestConfiguration.defaults,
                loadCoordinator: coordinator
            )
        }
    }

    private func searchIsMember(of movies: [Movie]) -> Bool {
        MovieMetadataMembershipResolver.containsMovie(
            tmdbId: MovieDetailUITestMetadata.searchID,
            title: MovieDetailUITestMetadata.title,
            year: RatingDraftUITestConfiguration.usesMissingMetadata ? nil : "2027",
            in: movies
        )
    }

    private var movieBinding: Binding<Movie> {
        let isBacklog = route == .backlog
        let id = isBacklog ? RatingDraftUITestFixture.backlogMovieID : RatingDraftUITestFixture.movieID
        let fallback = Movie(id: id, title: MovieDetailUITestMetadata.title, year: "2026")
        return Binding(
            get: {
                let movies = isBacklog ? fixture.movieStore.backlogMovies : fixture.movieStore.movies
                return movies.first { $0.id == id } ?? fallback
            },
            set: { updated in
                if isBacklog {
                    guard let index = fixture.movieStore.backlogMovies.firstIndex(where: { $0.id == id }) else { return }
                    fixture.movieStore.backlogMovies[index] = updated
                } else {
                    guard let index = fixture.movieStore.movies.firstIndex(where: { $0.id == id }) else { return }
                    fixture.movieStore.movies[index] = updated
                }
            }
        )
    }
}
#endif
