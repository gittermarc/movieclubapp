#if DEBUG
import Foundation
internal import SwiftUI

/// Owns the sheet above the production cells; filtering out a cell does not
/// recreate the common rating session or remove its completion/error feedback.
@MainActor
struct RatingDraftUITestMovieList: View {
    @EnvironmentObject private var movieStore: MovieStore
    @ObservedObject var fixture: RatingDraftUITestFixture
    @State private var showMovie = false
    @State private var viewStyle = MovieViewStyle.cards
    @State private var ratingRequest: MovieRatingFlowRequest?

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                if let failure = fixture.failureMessage {
                    Text(failure).accessibilityIdentifier("rating.fixture.failure")
                } else {
                    fixtureStatus
                        .dynamicTypeSize(.large)
                    HStack {
                        styleButton("Karten", style: .cards, id: "cards")
                        styleButton("Kompakt", style: .compactList, id: "compact")
                        styleButton("Poster", style: .posterGrid, id: "grid")
                    }
                    .buttonStyle(.bordered)
                    .dynamicTypeSize(.large)
                    movieCollection
                }
            }
            .navigationTitle("Entwurfstest")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { RatingDraftUITestControls(fixture: fixture) }
            }
            .navigationDestination(isPresented: $showMovie) {
                if let snapshot = fixture.primaryMovie {
                    MovieDetailView(
                        movie: movieBinding(snapshot), isBacklog: false, draftStore: fixture.draftStore,
                        uiDefaults: RatingDraftUITestConfiguration.defaults
                    )
                } else {
                    ContentUnavailableView("Film nicht verfügbar", systemImage: "film")
                }
            }
        }
        .sheet(item: $ratingRequest) { request in
            MovieRatingFlowHost(
                request: request, draftStore: fixture.draftStore,
                uiDefaults: RatingDraftUITestConfiguration.defaults
            )
                .safeAreaInset(edge: .top, spacing: 0) {
                    HStack {
                        Text("Teststeuerung")
                        Spacer()
                        RatingDraftUITestControls(fixture: fixture)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 6)
                    .background(.regularMaterial)
                }
        }
    }

    private var fixtureStatus: some View {
        VStack(spacing: 3) {
            Text("Offline-Test").accessibilityIdentifier("rating.fixture.ready")
            Button("Film öffnen") { showMovie = true }
                .accessibilityIdentifier("rating.fixture.openMovie")
            Button("Gruppenbewertungen öffnen") {
                ratingRequest = MovieRatingFlowRequest(
                    movieId: RatingDraftUITestFixture.movieID,
                    writeContext: movieStore.ratingWriteContext, entry: .groupRatings
                )
            }
            .accessibilityIdentifier("rating.fixture.openGroupRatings")
            Text("Abgegebene Bewertungen: \(fixture.primaryMovie?.ratings.count ?? 0)")
                .accessibilityIdentifier("rating.fixture.ratingCount")
            Text("Zweiter Film: \(movieStore.movies.first { $0.id == RatingDraftUITestFixture.secondMovieID }?.ratings.count ?? 0) Bewertungen")
                .accessibilityIdentifier("rating.fixture.secondRatingCount")
            Text(fixture.primaryMovie?.watchedDate == nil ? "Sehdatum fehlt" : "Sehdatum gesetzt")
                .accessibilityIdentifier("rating.fixture.watchedDate")
            Text("Detailaufrufe: \(OnboardingProgress.getDetailOpenCount(forGroupId: movieStore.currentGroupId) - fixture.initialDetailOpenCount)")
                .accessibilityIdentifier("rating.fixture.detailCount")
            Text("Sichtbare Filme: \(fixture.items.count)")
                .accessibilityIdentifier("rating.fixture.visibleCount")
            Text(fixture.submittedScoresDescription)
                .lineLimit(1)
                .accessibilityLabel(fixture.submittedScoresDescription)
                .accessibilityIdentifier("rating.fixture.savedScores")
            Text("Fazit: \(fixture.submittedPrimaryRating.flatMap { $0.fazitScore }.map { String($0) } ?? "nicht vergeben")")
                .accessibilityIdentifier("rating.fixture.savedVerdict")
            Text(fixture.submittedPrimaryRating?.comment ?? "Kein Kommentar")
                .lineLimit(2)
                .accessibilityLabel(fixture.submittedPrimaryRating?.comment ?? "Kein Kommentar")
                .accessibilityIdentifier("rating.fixture.savedComment")
        }
        .font(.caption)
    }

    @ViewBuilder
    private var movieCollection: some View {
        if viewStyle == .posterGrid {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                    ForEach(fixture.items) { item in
                        ContentPosterGridMovieLink(
                            movie: item.movie, source: movieBinding(item.movie), isBacklog: false,
                            draftStore: fixture.draftStore, onRateMovie: openRating,
                            onDeleteMovie: { movieStore.movies.removeAll { $0.id == item.movieId } }
                        )
                    }
                }
                .padding()
            }
        } else {
            List {
                ContentMoviesListSection(
                    items: fixture.items, movies: $movieStore.movies, isBacklog: false,
                    selectedViewStyle: viewStyle, query: "", displayScore: { $0.averageRating },
                    draftStore: fixture.draftStore, onRateMovie: openRating
                )
            }
            .listStyle(.plain)
        }
    }

    private func styleButton(_ title: String, style: MovieViewStyle, id: String) -> some View {
        Button(title) { viewStyle = style }
            .accessibilityIdentifier("rating.fixture.style.\(id)")
    }

    private func movieBinding(_ snapshot: Movie) -> Binding<Movie> {
        Binding(
            get: { movieStore.movies.first { $0.id == snapshot.id } ?? snapshot },
            set: { updated in
                guard let index = movieStore.movies.firstIndex(where: { $0.id == snapshot.id }) else { return }
                movieStore.movies[index] = updated
            }
        )
    }

    private func openRating(_ movieId: UUID) {
        ratingRequest = MovieRatingFlowRequest(
            movieId: movieId, writeContext: movieStore.ratingWriteContext, entry: .ownRating
        )
    }
}
#endif
