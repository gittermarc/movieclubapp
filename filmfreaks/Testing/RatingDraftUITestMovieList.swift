#if DEBUG
import Foundation
internal import SwiftUI

/// Owns the sheet above the production cells; filtering out a cell does not
/// recreate the common rating session or remove its completion/error feedback.
@MainActor
struct RatingDraftUITestMovieList: View {
    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @ObservedObject var fixture: RatingDraftUITestFixture
    @StateObject var itemsModel = ContentMovieItemsModel()
    @State private var showMovie = false
    @State var viewStyle = MovieViewStyle.cards
    @FocusState var listSearchIsFocused: Bool
    @State private var ratingRequest: MovieRatingFlowRequest?
    @State private var pendingDelete: ContentMovieDeleteRequest?

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                if let failure = fixture.failureMessage {
                    Text(failure).accessibilityIdentifier("rating.fixture.failure")
                } else {
                    if RatingDraftUITestConfiguration.usesCompactLists {
                        RatingDraftUITestListHeader(
                            fixture: fixture, visibleCount: visibleItems.count,
                            isCurrent: itemsModel.isCurrent(query: movieItemsInputs.querySignature) && !itemsModel.isBuilding,
                            viewStyle: $viewStyle,
                            resultCountIsAvailable: fixture.showsBacklog || fixture.personalFilter != .missingOwnRating || personalContext.isAvailable
                        )
                    } else if RatingDraftUITestConfiguration.usesPersonalList {
                        RatingDraftUITestListFilters(
                            fixture: fixture, visibleCount: visibleItems.count, viewStyle: $viewStyle
                        )
                        .dynamicTypeSize(.large)
                    } else {
                        fixtureStatus.dynamicTypeSize(.large)
                    }
                    if !RatingDraftUITestConfiguration.usesCompactLists {
                        HStack {
                            styleButton("Karten", style: .cards, id: "cards")
                            styleButton("Kompakt", style: .compactList, id: "compact")
                            styleButton("Poster", style: .posterGrid, id: "grid")
                        }
                        .buttonStyle(.bordered)
                        .dynamicTypeSize(.large)
                    }
                    if RatingDraftUITestConfiguration.usesCompactLists {
                        productionMovieCollection
                    } else {
                        movieCollection
                    }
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
                .frame(maxWidth: RatingDraftUITestConfiguration.editorCinemaPreset != nil
                    && RatingDraftUITestConfiguration.usesNarrowScreen ? 320 : nil)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if RatingDraftUITestConfiguration.editorCinemaPreset == nil {
                        HStack {
                            Text("Teststeuerung")
                            if RatingDraftUITestConfiguration.usesPersonalList {
                                Text("Sichtbare Filme: \(visibleItems.count)")
                                    .font(.caption)
                                    .accessibilityIdentifier("rating.fixture.sheetVisibleCount")
                            }
                            Spacer()
                            RatingDraftUITestControls(fixture: fixture)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                        .background(.regularMaterial)
                    }
                }
        }
        .sheet(isPresented: $fixture.showsMemberPicker) {
            RatingDraftUITestMemberPicker(fixture: fixture)
        }
        .sheet(isPresented: $fixture.showsGroupPicker) {
            RatingDraftUITestGroupPicker(fixture: fixture)
        }
        .sheet(isPresented: $fixture.showsActivity) {
            NavigationStack {
                ContentUnavailableView("Keine neuen Aktivitäten", systemImage: "bell")
                    .accessibilityIdentifier("rating.fixture.activity")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Fertig") { fixture.showsActivity = false }
                        }
                    }
            }
        }
        .onChange(of: inputSignature, initial: true) { _, _ in
            itemsModel.update(movieItemsInputs)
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
            Text("Sichtbare Filme: \(visibleItems.count)")
                .accessibilityIdentifier("rating.fixture.visibleCount")
            Text(fixture.personalFilter == .missingOwnRating ? "Meine Bewertung fehlt" : "Alle")
                .accessibilityIdentifier("rating.fixture.personalFilter")
            Text(fixture.showsBacklog ? "Backlog" : "Gesehen")
                .accessibilityIdentifier("rating.fixture.activeList")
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
        if let state = emptyState {
            ContentMovieItemsEmptyView(
                state: state, isBacklog: fixture.showsBacklog,
                hasSearch: !fixture.searchText.isEmpty,
                hasPersonFilter: fixture.personFilter != nil,
                hasPersonalFilter: !fixture.showsBacklog && fixture.personalFilter == .missingOwnRating,
                onClearSearch: { fixture.searchText = "" },
                onClearPersonFilter: { fixture.filterByUser = nil },
                onClearPersonalFilter: { fixture.personalFilter = .all },
                onSelectMember: { fixture.showsMemberPicker = true }
            )
        } else if viewStyle == .posterGrid {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                    ForEach(visibleItems) { item in
                        ContentPosterGridMovieLink(
                            movie: item.movie, source: movieBinding(item.movie), isBacklog: fixture.showsBacklog,
                            draftStore: fixture.draftStore, onRateMovie: openRating,
                            onDeleteMovie: { removeMovie(item.movieId) }, ownRatingStatus: item.ownRatingStatus
                        )
                    }
                }
                .padding()
            }
        } else {
            List {
                ContentMoviesListSection(
                    items: visibleItems, movies: sourceMovies, isBacklog: fixture.showsBacklog,
                    selectedViewStyle: viewStyle, query: fixture.searchText,
                    draftStore: fixture.draftStore, onRateMovie: openRating, pendingDelete: $pendingDelete
                )
            }
            .listStyle(.plain)
            .modifier(ContentMovieDeleteAlert(pending: $pendingDelete))
        }
    }

    private func styleButton(_ title: String, style: MovieViewStyle, id: String) -> some View {
        Button(title) { viewStyle = style }
            .accessibilityIdentifier("rating.fixture.style.\(id)")
    }

    private func movieBinding(_ snapshot: Movie) -> Binding<Movie> {
        Binding(
            get: { sourceMovies.wrappedValue.first { $0.id == snapshot.id } ?? snapshot },
            set: { updated in
                guard let index = sourceMovies.wrappedValue.firstIndex(where: { $0.id == snapshot.id }) else { return }
                sourceMovies.wrappedValue[index] = updated
            }
        )
    }

    func openRating(_ movieId: UUID) {
        ratingRequest = MovieRatingFlowRequest(
            movieId: movieId, writeContext: movieStore.ratingWriteContext, entry: .ownRating
        )
    }
}
#endif
