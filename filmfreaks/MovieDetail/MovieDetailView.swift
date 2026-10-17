//
//  MovieDetailView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

internal import SwiftUI
internal import UIKit

@MainActor
struct MovieDetailView: View {

    @Binding var movie: Movie
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss

    // Watch Providers Region (Land)
    @AppStorage(WatchProvidersRegionSettings.storageKey)
    var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    var isBacklog: Bool

    @State var localWatchedDate: Date = Date()
    @State var localWatchedLocation: String = ""
    @State var localSuggestedBy: String = ""

    @StateObject var loadCoordinator = MovieDetailLoadCoordinator()

    // Streaming-Anbieter (Watch Providers)
    @State var showWatchProvidersRegionPicker: Bool = false

    /// Effektives Land für Watch Providers (leer == automatisch/Device)
    var effectiveWatchProvidersRegionCode: String {
        WatchProvidersRegionSettings.effectiveRegionCode(from: watchProvidersRegionCode)
        ?? WatchProvidersRegionSettings.deviceRegionCode()
    }

    private var isWatchProvidersRegionAutomatic: Bool {
        watchProvidersRegionCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // Overview expand
    @State var isOverviewExpanded = false

    // Cast klickbar
    @State var selectedPerson: SelectedPerson?

    // Draft status is read-only here; only the presented flow owns an editor.
    let ratingDraftStore: RatingDraftStore?
    let ratingUIDefaults: UserDefaults
    @StateObject var ratingDraftStatus: MovieRatingDraftStatusProjection
    @State var ratingFlowRequest: MovieRatingFlowRequest?
    @State var ratingStatusRevision = 0

    init(movie: Binding<Movie>, isBacklog: Bool, draftStore: RatingDraftStore? = nil, uiDefaults: UserDefaults = .standard) {
        self._movie = movie
        self.isBacklog = isBacklog
        self.ratingDraftStore = draftStore
        self.ratingUIDefaults = uiDefaults
        self._ratingDraftStatus = StateObject(wrappedValue: MovieRatingDraftStatusProjection(store: draftStore))
    }

    // Trailer Fallback: In-App (SFSafariViewController)
    @State var isTrailerSafariShown = false

    // Detail-Recommendations / Filmreihen
    @State var metadataDetailResult: TMDbMovieResult?

    // MARK: - Metadaten aus TMDb
    // (ausgelagert in MovieDetailView+Derived.swift)

    // MARK: - Body

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.systemGroupedBackground)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    MovieMetadataHeroHeaderView(
                        posterURL: heroPosterURL,
                        backdropURL: heroBackdropURL,
                        posterFallbackBackgroundURL: heroPosterFallbackBackgroundURL,
                        title: movie.title,
                        yearText: movie.year,
                        tmdbRating: movie.tmdbRating,
                        groupRating: movie.groupAverage(for: displaySettings.ratingDisplayMode),
                        runtimeText: runtimeText,
                        certificationText: certificationText
                    )

                    if ratingEligibility.canSubmitRating {
                        Button {
                            openRatingFlow(entry: .ownRating)
                        } label: {
                            Label(ownRatingActionTitle, systemImage: "star.bubble")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 32)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("rating.editor.open")
                    }

                    // Titel & Basisinfos
                    MovieDetailTitleSectionView(
                        title: movie.title,
                        year: movie.year,
                        taglineText: taglineText,
                        releaseDateText: nil,
                        originalTitleText: nil,
                        originalLanguageText: nil,
                        tmdbRating: movie.tmdbRating
                    )

                    // Watch Providers
                    MovieDetailWatchProvidersSectionView(
                        isLoading: loadCoordinator.isLoadingWatchProviders,
                        didLoad: loadCoordinator.didLoadWatchProviders,
                        country: loadCoordinator.watchProvidersCountry,
                        link: loadCoordinator.watchProvidersLink,
                        regionCode: effectiveWatchProvidersRegionCode,
                        isAutomatic: isWatchProvidersRegionAutomatic
                    ) {
                        showWatchProvidersRegionPicker = true
                    }

                    if let factsPresentation {
                        MovieDetailSectionCard(title: "Fakten") {
                            MovieFactsGridView(presentation: factsPresentation)
                        }
                    }

                    // Handlung
                    MovieDetailOverviewSectionView(
                        overviewText: overviewText,
                        isExpanded: $isOverviewExpanded
                    )

                    // Gesehen / Ort / Vorgeschlagen von
                    MovieDetailSectionCard(title: isBacklog ? "Backlog" : "Gesehen") {
                        MovieDetailWatchedSectionView(
                            isBacklog: isBacklog,
                            localWatchedDate: $localWatchedDate,
                            localWatchedLocation: $localWatchedLocation,
                            localSuggestedBy: $localSuggestedBy,
                            locationOptions: locationOptions,
                            suggestedByOptions: suggestedByOptions
                        ) {
                            markAsWatched()
                        }
                    }

                    // TMDb Loading/Error
                    if loadCoordinator.isLoadingDetails {
                        MovieDetailSectionCard {
                            HStack {
                                ProgressView()
                                Text("Lade zusätzliche Infos …")
                                    .font(.subheadline)
                            }
                        }
                    }

                    if let error = loadCoordinator.detailsError {
                        MovieDetailSectionCard {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }

                    // Infos
                    if director != nil
                        || !castList.isEmpty
                        || !keywordNames.isEmpty
                        || trailerKey != nil
                        || !genreNames.isEmpty {

                        MovieDetailSectionCard(title: "Infos zum Film") {
                            MovieDetailFilmInfoSectionView(
                                movie: movie,
                                runtimeText: nil,
                                genreNames: genreNames,
                                director: director,
                                castList: castList,
                                keywordNames: keywordNames,
                                trailerKey: trailerKey,
                                trailerPreviewURL: trailerPreviewURL,
                                trailerWatchURL: trailerWatchURL,
                                selectedPerson: $selectedPerson,
                                isTrailerSafariShown: $isTrailerSafariShown
                            )
                        }
                    }

                    if let collectionPresentation {
                        MovieCollectionSectionView(
                            presentation: collectionPresentation,
                            onOpenDetail: openMetadataDetail,
                            onAddToBacklog: addMetadataResultToBacklog
                        )
                    }

                    if let recommendationsPresentation {
                        MovieRecommendationsSectionView(
                            presentation: recommendationsPresentation,
                            onOpenDetail: openMetadataDetail,
                            onAddToBacklog: addMetadataResultToBacklog
                        )
                    }

                    if ratingEligibility.canSubmitRating {
                        MovieDetailRatingsTeaserCardView(
                            averageRating: movie.averageRating,
                            averageFazit: movie.averageFazit,
                            ratingsCount: movie.ratings.count,
                            selectedUser: userStore.selectedUser,
                            members: userStore.users,
                            groupId: userStore.currentGroupId,
                            hasPendingChanges: ratingDraftStatus.context == ratingDraftContext && ratingDraftStatus.hasDraft,
                            ratingsPreview: Array(sortedRatings.prefix(2)),
                            tintSoftBackground: displaySettings.tintSoftBackground
                        ) {
                            openRatingFlow(entry: .groupRatings)
                        }
                        .accessibilityIdentifier("rating.group.open")
                        if let error = ratingDraftStatus.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    } else if ratingEligibility == .unavailable {
                        MovieDetailSectionCard {
                            Label("Film nicht mehr verfügbar", systemImage: "film")
                            Text("Ein vorhandener Bewertungsentwurf bleibt lokal erhalten. Er kann den Film nicht wiederherstellen.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        MovieDetailRatingsLockedCardView(movieTitle: movie.title)
                    }

                    Spacer()
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .navigationTitle(movie.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedPerson) { person in
            TMDbPersonDetailSheet(
                personId: person.id,
                fallbackName: person.name,
                roleOrCharacter: person.subtitle
            )
        }
        .sheet(isPresented: $isTrailerSafariShown) {
            if let url = trailerWatchURL {
                SafariView(url: url)
                    .ignoresSafeArea()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.largeTitle)
                    Text("Trailer nicht verfügbar.")
                        .font(.headline)
                    Button("Schließen") { isTrailerSafariShown = false }
                }
                .padding()
            }
        }
        .sheet(isPresented: $showWatchProvidersRegionPicker) {
            NavigationStack {
                WatchProvidersRegionPickerView()
            }
        }
        .sheet(item: $metadataDetailResult) { result in
            NavigationStack {
                SearchResultDetailView(
                    result: result,
                    existingWatched: movieStore.movies,
                    existingBacklog: movieStore.backlogMovies,
                    isInitiallyInWatched: MovieMetadataMembershipResolver.containsMovie(
                        tmdbId: result.id,
                        title: result.title,
                        year: MovieMetadataMembershipResolver.year(from: result.release_date),
                        in: movieStore.movies
                    ),
                    isInitiallyInBacklog: MovieMetadataMembershipResolver.containsMovie(
                        tmdbId: result.id,
                        title: result.title,
                        year: MovieMetadataMembershipResolver.year(from: result.release_date),
                        in: movieStore.backlogMovies
                    ),
                    onAddToWatched: addMetadataMovieToWatched,
                    onAddToBacklog: addMetadataMovieToBacklog
                )
            }
        }
        .sheet(item: $ratingFlowRequest, onDismiss: { ratingStatusRevision += 1 }) { request in
            MovieRatingFlowHost(request: request, draftStore: ratingDraftStore, uiDefaults: ratingUIDefaults)
        }
        .onAppear { handleOnAppear() }
        .task(id: ratingDraftContext) { await refreshRatingDraftStatus() }
        .task(id: ratingStatusRevision) { await refreshRatingDraftStatus() }
        .onChange(of: localWatchedDate) { _, newDate in
            handleWatchedDateChange(newDate)
        }
        .onChange(of: localWatchedLocation) { _, newLocation in
            handleWatchedLocationChange(newLocation)
        }
        .onChange(of: localSuggestedBy) { _, newSuggested in
            handleSuggestedByChange(newSuggested)
        }
        .onChange(of: watchProvidersRegionCode) { _, _ in
            handleWatchProvidersRegionChange()
        }
    }

    // MARK: - Backlog

    private func markAsWatched() {
        if let index = movieStore.backlogMovies.firstIndex(where: { $0.id == movie.id }) {
            var movedMovie = movieStore.backlogMovies.remove(at: index)
            if movedMovie.watchedDate == nil {
                movedMovie.watchedDate = Date()
            }
            if !movieStore.movies.contains(where: { $0.id == movedMovie.id }) {
                movieStore.movies.append(movedMovie)
            }
        }
        dismiss()
    }

    // MARK: - TMDb Load
    // (ausgelagert in MovieDetailView+TMDb.swift)
}

// MARK: - Preview

#Preview {
    NavigationStack {
        MovieDetailView(
            movie: .constant(
                Movie(
                    title: "Inception",
                    year: "2010",
                    tmdbRating: 8.8,
                    ratings: [],
                    posterPath: nil,
                    tmdbId: 27205
                )
            ),
            isBacklog: true
        )
        .environmentObject(UserStore())
        .environmentObject(MovieStore.preview())
        .environmentObject(DisplaySettings())
    }
}
