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
    var onAddToWatched: (Movie) -> Void
    var onAddToBacklog: (Movie) -> Void

    // Neue Zustände: Ist der Film schon in einer Liste?
    @State var isInWatched: Bool
    @State var isInBacklog: Bool
    @State var localWatchedMovies: [Movie]
    @State var localBacklogMovies: [Movie]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.movieDetailPresentationOverrides) private var presentationOverrides

    // ✅ NEU: User-Setting für Watch Providers Region (Land)
    @AppStorage(WatchProvidersRegionSettings.storageKey, store: DataSafetyRuntime.defaults)
    var watchProvidersRegionCode: String = WatchProvidersRegionSettings.deviceRegionCode()

    @StateObject var loadCoordinator: MovieMetadataLoadCoordinator

    @State var showWatchProvidersRegionPicker: Bool = false

    // ✅ UI-States (wie MovieDetailView)
    @State var isOverviewExpanded: Bool = false
    @State var selectedPerson: SRSelectedPerson?

    // ✅ Trailer Fallback: In-App (SFSafariViewController)
    @State var isTrailerSafariShown = false

    // Detail-Recommendations / Filmreihen
    @State var metadataDetailResult: TMDbMovieResult?

    // Custom init, damit wir den Status von außen übergeben können
    init(
        result: TMDbMovieResult,
        existingWatched: [Movie] = [],
        existingBacklog: [Movie] = [],
        isInitiallyInWatched: Bool,
        isInitiallyInBacklog: Bool,
        onAddToWatched: @escaping (Movie) -> Void,
        onAddToBacklog: @escaping (Movie) -> Void,
        loadCoordinator: MovieMetadataLoadCoordinator? = nil
    ) {
        self.result = result
        self.onAddToWatched = onAddToWatched
        self.onAddToBacklog = onAddToBacklog
        _isInWatched = State(initialValue: isInitiallyInWatched)
        _isInBacklog = State(initialValue: isInitiallyInBacklog)
        _localWatchedMovies = State(initialValue: existingWatched)
        _localBacklogMovies = State(initialValue: existingBacklog)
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

            ScrollView {
                MovieDetailReadableContent {
                    detailContent(onDone: { dismiss() })
                }
            }
            .accessibilityIdentifier("search.detail.scroll")
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .navigationTitle(result.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedPerson) { person in
            if let presentationOverrides {
                presentationOverrides.person(person.id, person.name, person.subtitle)
            } else {
                SRTMDbPersonDetailSheet(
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
            NavigationStack {
                SearchResultDetailView(
                    result: result,
                    existingWatched: localWatchedMovies,
                    existingBacklog: localBacklogMovies,
                    isInitiallyInWatched: MovieMetadataMembershipResolver.containsMovie(
                        tmdbId: result.id,
                        title: result.title,
                        year: MovieMetadataMembershipResolver.year(from: result.release_date),
                        in: localWatchedMovies
                    ),
                    isInitiallyInBacklog: MovieMetadataMembershipResolver.containsMovie(
                        tmdbId: result.id,
                        title: result.title,
                        year: MovieMetadataMembershipResolver.year(from: result.release_date),
                        in: localBacklogMovies
                    ),
                    onAddToWatched: addMetadataMovieToWatched,
                    onAddToBacklog: addMetadataMovieToBacklog
                )
            }
        }
        .onAppear {
            if loadCoordinator.details == nil {
                Task { await loadDetails() }
            }
        }
        .onChange(of: result.id) { _, _ in
            isOverviewExpanded = false
            metadataDetailResult = nil
            Task { await loadDetails() }
        }
        .onChange(of: watchProvidersRegionCode) { _, _ in
            Task { await reloadWatchProvidersOnly() }
        }
    }
}

#Preview {
    SearchResultDetailView(
        result: TMDbMovieResult(
            id: 1,
            title: "Beispiel-Film",
            release_date: "2020-01-01",
            vote_average: 7.5,
            poster_path: nil
        ),
        isInitiallyInWatched: false,
        isInitiallyInBacklog: false,
        onAddToWatched: { _ in },
        onAddToBacklog: { _ in }
    )
    .environmentObject(DisplaySettings())
}
