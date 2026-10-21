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
    @Environment(\.movieDetailPresentationOverrides) private var presentationOverrides

    // Watch Providers Region (Land)
    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    var isBacklog: Bool

    @State var localWatchedDate: Date = Date()
    @State var localWatchedLocation: String = ""
    @State var localSuggestedBy: String = ""

    @StateObject var loadCoordinator: MovieDetailLoadCoordinator

    // Streaming-Anbieter (Watch Providers)
    @State var showWatchProvidersRegionPicker: Bool = false

    /// Effektives Land für Watch Providers (leer == automatisch/Device)
    var effectiveWatchProvidersRegionCode: String {
        WatchProvidersRegionSettings.effectiveRegionCode(from: watchProvidersRegionCode)
        ?? WatchProvidersRegionSettings.deviceRegionCode()
    }

    var isWatchProvidersRegionAutomatic: Bool {
        watchProvidersRegionCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // Overview expand
    @State var isOverviewExpanded = false

    // Cast klickbar
    @State var selectedPerson: SelectedPerson?

    // Draft status is read-only here; only the presented flow owns an editor.
    let ratingDraftStore: RatingDraftStore?
    let ratingUIDefaults: UserDefaults
    let onRatingRequest: ((MovieRatingFlowRequest) -> Void)?
    let externalRatingStatusRevision: UUID?
    @StateObject var ratingDraftStatus: MovieRatingDraftStatusProjection
    @State var ratingFlowRequest: MovieRatingFlowRequest?
    @State var ratingStatusRevision = 0

    init(
        movie: Binding<Movie>, isBacklog: Bool, draftStore: RatingDraftStore? = nil,
        uiDefaults: UserDefaults = DataSafetyRuntime.defaults, loadCoordinator: MovieDetailLoadCoordinator? = nil,
        onRatingRequest: ((MovieRatingFlowRequest) -> Void)? = nil,
        externalRatingStatusRevision: UUID? = nil
    ) {
        self._movie = movie
        self.isBacklog = isBacklog
        self.ratingDraftStore = draftStore
        self.ratingUIDefaults = uiDefaults
        self.onRatingRequest = onRatingRequest
        self.externalRatingStatusRevision = externalRatingStatusRevision
        self._loadCoordinator = StateObject(wrappedValue: loadCoordinator ?? MovieDetailLoadCoordinator())
        self._ratingDraftStatus = StateObject(wrappedValue: MovieRatingDraftStatusProjection(store: draftStore))
    }

    // Trailer Fallback: In-App (SFSafariViewController)
    @State var isTrailerSafariShown = false

    // Detail-Recommendations / Filmreihen
    @State var metadataDetailResult: TMDbMovieResult?
    @State var metadataDetailCollection: MovieSearchCollection?
    @State var metadataSourceContext: MovieRatingWriteContext?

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
                MovieDetailReadableContent {
                    detailContent
                }
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .navigationTitle(movie.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedPerson) { person in
            if let presentationOverrides {
                presentationOverrides.person(person.id, person.name, person.subtitle)
            } else {
                TMDbPersonDetailSheet(
                    personId: person.id,
                    fallbackName: person.name,
                    roleOrCharacter: person.subtitle
                )
            }
        }
        .sheet(isPresented: $isTrailerSafariShown) {
            if let url = trailerWatchURL {
                if let presentationOverrides {
                    presentationOverrides.trailer(url)
                } else {
                    SafariView(url: url)
                        .ignoresSafeArea()
                }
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
            if let metadataDetailCollection, let metadataSourceContext,
               metadataDetailCollection.isCurrent(metadataSourceContext) {
                NavigationStack {
                    SearchResultDetailView(
                        result: result,
                        collection: metadataDetailCollection,
                        context: metadataSourceContext
                    )
                }
            }
        }
        .sheet(item: $ratingFlowRequest, onDismiss: { ratingStatusRevision += 1 }) { request in
            MovieRatingFlowHost(request: request, draftStore: ratingDraftStore, uiDefaults: ratingUIDefaults)
        }
        .onAppear {
            if metadataSourceContext == nil { metadataSourceContext = movieStore.ratingWriteContext }
            handleOnAppear()
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            metadataDetailResult = nil
            metadataDetailCollection = nil
        }
        .task(id: ratingDraftContext) { await refreshRatingDraftStatus() }
        .task(id: ratingStatusRevision) { await refreshRatingDraftStatus() }
        .onChange(of: externalRatingStatusRevision) { _, _ in
            Task { await refreshRatingDraftStatus() }
        }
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

    func markAsWatched() {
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
        .environmentObject(UserStore.preview())
        .environmentObject(MovieStore.preview())
        .environmentObject(DisplaySettings())
    }
}
