//
//  SearchResultDetailView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

internal import SwiftUI

@MainActor
struct SearchResultDetailView: View {

    let result: TMDbMovieResult
    @ObservedObject var collection: MovieSearchCollection
    @EnvironmentObject var feedback: MovieFeedbackStore
    @StateObject var feedbackActions = MovieFeedbackActions()
    @State var feedbackActivation = UUID()
    let context: MovieRatingWriteContext
    @State var actionContext: MovieSearchActionContext
    let isCurrentDestination: @MainActor () -> Bool
    @State var recommendationFocus: SearchResultRecommendationFocus
    @MovieDetailAccessibility var accessibility

    @Environment(\.dismiss) var dismiss
    @Environment(\.movieDetailPresentationOverrides) private var presentationOverrides

    // ✅ NEU: User-Setting für Watch Providers Region (Land)
    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    @StateObject var loadCoordinator: MovieMetadataLoadCoordinator
    private let injectedMetadata: MovieMetadataLoadCoordinator.Dependencies?

    @State var showWatchProvidersRegionPicker: Bool = false

    // ✅ UI-States (wie MovieDetailView)
    @State var isOverviewExpanded: Bool = false
    @State var selectedPerson: SRSelectedPerson?

    // ✅ Trailer Fallback: In-App (SFSafariViewController)
    @State var isTrailerSafariShown = false

    // Detail-Recommendations / Filmreihen
    @State var metadataDetailResult: TMDbMovieResult?

    init(
        result: TMDbMovieResult,
        collection: MovieSearchCollection,
        context: MovieRatingWriteContext,
        actionContext: MovieSearchActionContext? = nil,
        loadCoordinator: MovieMetadataLoadCoordinator? = nil,
        focusRecommendations: Bool = false,
        isCurrentDestination: @escaping @MainActor () -> Bool = { true }
    ) {
        self.result = result
        self.collection = collection
        self.context = context
        self.isCurrentDestination = isCurrentDestination
        injectedMetadata = loadCoordinator?.dependencies
        _recommendationFocus = State(initialValue: SearchResultRecommendationFocus(
            target: focusRecommendations ? result.id : nil
        ))
        _actionContext = State(initialValue: actionContext ?? collection.actionContext)
        _loadCoordinator = StateObject(wrappedValue: loadCoordinator ?? MovieMetadataLoadCoordinator())
    }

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

            if isCurrentContext {
                detailScroll
            } else {
                ContentUnavailableView("Gruppe oder Profil gewechselt", systemImage: "person.2.slash")
            }
        }
        .navigationTitle(result.title)
        .environment(\.posterImageScope, collection.posterImageScope(for: actionContext))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedPerson) { person in
            if isCurrentContext, let presentationOverrides {
                presentationOverrides.person(person.id, person.name, person.subtitle)
            } else if isCurrentContext {
                SRTMDbPersonDetailSheet(
                    personId: person.id,
                    fallbackName: person.name,
                    roleOrCharacter: person.subtitle
                )
            }
        }
        .sheet(isPresented: $isTrailerSafariShown) {
            if isCurrentContext, let url = trailerWatchURL {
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
            if isCurrentContext {
                NavigationStack {
                    WatchProvidersRegionPickerView()
                }
            }
        }
        .sheet(item: $metadataDetailResult) { result in
            if isCurrentContext {
                NavigationStack {
                    SearchResultDetailView(
                        result: result,
                        collection: collection,
                        context: context,
                        actionContext: actionContext,
                        loadCoordinator: injectedMetadata.map { MovieMetadataLoadCoordinator(dependencies: $0) },
                        isCurrentDestination: { isCurrentContext && metadataDetailResult == result }
                    )
                }
            }
        }
        .task(id: loadIdentity) {
            await loadIfNeeded()
            guard !Task.isCancelled, isCurrentContext, !isLoading,
                  recommendationFocus.target == result.id else { return }
            recommendationFocus.finishLoading(for: result.id)
        }
        .onDisappear {
            feedbackActivation = UUID()
            cancelRecommendationScroll()
            loadCoordinator.suspendInFlightLoads()
        }
        .onChange(of: hasPresentedChild) { _, presented in
            if presented { cancelRecommendationScroll() }
        }
        .onChange(of: result.id) { _, _ in
            feedbackActivation = UUID()
            recommendationFocus = SearchResultRecommendationFocus()
            isOverviewExpanded = false
            metadataDetailResult = nil
        }
        .onChange(of: collection.actionContext) { _, _ in
            guard !isCurrentContext else { return }
            cancelRecommendationScroll()
            loadCoordinator.suspendInFlightLoads()
            metadataDetailResult = nil
            selectedPerson = nil
            isTrailerSafariShown = false
            showWatchProvidersRegionPicker = false
            if isCurrentDestination() { dismiss() }
        }
    }
}

#Preview {
    let movies = MovieStore.preview()
    let context = movies.ratingWriteContext
    SearchResultDetailView(
        result: TMDbMovieResult(
            id: 1,
            title: "Beispiel-Film",
            release_date: "2020-01-01",
            vote_average: 7.5,
            poster_path: nil
        ),
        collection: MovieSearchCollection(context: context),
        context: context
    )
    .environmentObject(DisplaySettings())
    .environmentObject(MovieFeedbackStore(movies: movies, users: UserStore.preview(),
        disk: MovieFeedbackDisk(root: movies.persistence.rootURL, allowsAccess: { false })))
}
