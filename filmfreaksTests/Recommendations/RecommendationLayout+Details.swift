#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

extension RecommendationLayout {
    func checkDetails() async throws {
        let rig = try MovieFeedbackTestRig()
        defer {
            rig.movies.persistence.flushPendingWritesForTesting()
            rig.dispose()
        }
        let store = rig.makeStore()
        _ = try await rig.loadedContext(store)
        let collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let source = MovieMetadataTestFixtures.makeMovieResult(id: 42, title: "Kino")
        let controls: [Part] = [.detailOpen, .detailMenu, .detailBacklog]
        let external = coordinator(similar: true)
        try await measure("Suchdetail mit Sprungziel", actions: controls, texts: [.detailTitle],
                          scroll: .automaticTarget) {
            NavigationStack {
                SearchResultDetailView(
                    result: source, collection: collection, context: collection.currentContext,
                    loadCoordinator: external, focusRecommendations: true
                )
            }
            .environmentObject(rig.movies)
            .environmentObject(rig.users)
            .environmentObject(store)
        }
        #expect(external.recommendations == [hit])
        #expect(external.recommendationsSource == .similar)

        let local = coordinator(similar: false)
        let movie = MovieTasteClubFixture.film(42, [])
        rig.movies.movies = [movie]
        rig.resources.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        try await measure("Bibliotheksdetail", actions: controls, texts: [.detailTitle],
                          scroll: .lastSection) {
            MovieDetailView(
                movie: .constant(movie), isBacklog: false,
                uiDefaults: rig.resources.defaults, loadCoordinator: local
            )
            .environmentObject(rig.movies)
            .environmentObject(rig.users)
            .environmentObject(store)
        }
        #expect(local.recommendations == [hit])
        #expect(local.recommendationsSource == .recommendations)
    }

    /// The two actual detail hosts load page one independently. Keep earlier
    /// sections short, including at AX5, and use the long title for the card.
    private func coordinator(similar: Bool) -> MovieMetadataLoadCoordinator {
        let page = TMDbSearchResponse(page: 1, results: [hit], total_pages: 1, total_results: 1)
        let empty = TMDbSearchResponse(page: 1, results: [], total_pages: 1, total_results: 0)
        let now = MovieTasteClubFixture.date
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                MovieMetadataTestFixtures.makeDetails(
                    id: id, title: "Kino", originalLanguage: nil, genres: nil, keywords: nil, credits: nil,
                    productionCompanies: nil, productionCountries: nil, spokenLanguages: nil,
                    status: nil, homepage: nil, budget: nil, revenue: nil
                )
            },
            fetchMovieWatchProviders: { _, _ in nil },
            fetchMovieRecommendations: { _, _ in similar ? empty : page },
            fetchMovieSimilar: { _, _ in page },
            now: { now }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
    }
}
#endif
