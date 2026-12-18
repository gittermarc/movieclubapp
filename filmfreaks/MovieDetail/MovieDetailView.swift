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
    @EnvironmentObject var feedback: MovieFeedbackStore
    @StateObject var feedbackActions = MovieFeedbackActions()
    @State var feedbackActivation = UUID()
    @EnvironmentObject var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appRatingHandoff) private var ratingHandoff
    @Environment(\.movieDetailPresentationOverrides) private var presentationOverrides

    // Watch Providers Region (Land)
    @AppStorage var watchProvidersRegionCode: String

    var isBacklog: Bool

    @StateObject var personalInfoEditor: MovieDetailPersonalInfoEditor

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
    @State private var presentedRatingID: UUID?
    @State var ratingStatusRevision = 0

    init(
        movie: Binding<Movie>, isBacklog: Bool, draftStore: RatingDraftStore? = nil,
        uiDefaults: UserDefaults = DataSafetyRuntime.defaults, loadCoordinator: MovieDetailLoadCoordinator? = nil,
        onRatingRequest: ((MovieRatingFlowRequest) -> Void)? = nil,
        externalRatingStatusRevision: UUID? = nil,
        personalInfoEditor: MovieDetailPersonalInfoEditor? = nil
    ) {
        self._movie = movie
        self.isBacklog = isBacklog
        self.ratingDraftStore = draftStore
        self.ratingUIDefaults = uiDefaults
        self._watchProvidersRegionCode = AppStorage(
            wrappedValue: WatchProvidersRegionSettings.deviceRegionCode(),
            WatchProvidersRegionSettings.storageKey, store: uiDefaults
        )
        self.onRatingRequest = onRatingRequest
        self.externalRatingStatusRevision = externalRatingStatusRevision
        self._loadCoordinator = StateObject(wrappedValue: loadCoordinator ?? MovieDetailLoadCoordinator())
        self._ratingDraftStatus = StateObject(wrappedValue: MovieRatingDraftStatusProjection(store: draftStore))
        self._personalInfoEditor = StateObject(wrappedValue: personalInfoEditor ?? MovieDetailPersonalInfoEditor())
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
        let recommendations = recommendationFeed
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
                    detailContent(recommendations: recommendations)
                }
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { recommendations.status }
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
                        context: metadataSourceContext,
                        isCurrentDestination: { metadataDetailResult == result }
                    )
                }
            }
        }
        .sheet(item: $ratingFlowRequest, onDismiss: {
            ratingStatusRevision += 1
            let id = presentedRatingID
            presentedRatingID = nil
            if let id { ratingHandoff?.didDismiss(id: id) }
        }) { request in
            MovieRatingFlowHost(request: request, draftStore: ratingDraftStore, uiDefaults: ratingUIDefaults)
                .onAppear { presentedRatingID = request.id }
        }
        .sheet(item: personalInfoEditor.dateSelectionPresentation) { selection in
            MovieWatchedDateEditorView(selection: selection, editor: personalInfoEditor)
        }
        .onAppear {
            if metadataSourceContext == nil { metadataSourceContext = movieStore.ratingWriteContext }
            handleOnAppear()
        }
        .onDisappear { feedbackActivation = UUID() }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            metadataDetailResult = nil
            metadataDetailCollection = nil
            personalInfoEditor.invalidate()
            loadCoordinator.suspendInFlightLoads()
        }
        .onChange(of: movie.id) { _, _ in activatePersonalInfoEditor() }
        .onChange(of: isBacklog) { _, _ in activatePersonalInfoEditor() }
        .task(id: ratingDraftContext) { await refreshRatingDraftStatus() }
        .task(id: ratingStatusRevision) { await refreshRatingDraftStatus() }
        .onChange(of: externalRatingStatusRevision) { _, _ in
            Task { await refreshRatingDraftStatus() }
        }
        .onChange(of: watchProvidersRegionCode) { _, _ in
            handleWatchProvidersRegionChange()
        }
    }

    // MARK: - Backlog

    func markAsWatched(target: MovieDetailEditTarget?) {
        if personalInfoEditor.markAsWatched(for: target) { dismiss() }
    }

    // MARK: - TMDb Load
    // (ausgelagert in MovieDetailView+TMDb.swift)
}

// MARK: - Preview

#Preview {
    let movies = MovieStore.preview()
    let users = UserStore.preview()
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
        .environmentObject(users)
        .environmentObject(movies)
        .environmentObject(MovieFeedbackStore(movies: movies, users: users,
            disk: MovieFeedbackDisk(root: movies.persistence.rootURL, allowsAccess: { false })))
        .environmentObject(DisplaySettings())
    }
}
