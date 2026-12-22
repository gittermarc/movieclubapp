#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieDetailThemeHostingTests {
    @Test(arguments: ["library", "search"])
    func filmAndSearchKeepTheSameArtworkAndMetadataRequests(origin: String) async throws {
        try await checkOpenFilm(origin: origin, backdrop: true)
    }

    @Test(arguments: ["library", "search"])
    func failedPosterWithoutBackdropDoesNotRetryOnThemeChange(origin: String) async throws {
        try await checkOpenFilm(origin: origin, backdrop: false)
    }

    private func checkOpenFilm(origin: String, backdrop: Bool) async throws {
        let scenario = backdrop ? "TMC_DETAIL:backdrop" : "TMC_DETAIL:noBackdrop"
        let label = "TMC_DETAIL:\(origin) \(scenario)"
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        let display = fixture.displaySettings
        display.applyPreset(.redCarpet)
        let store = fixture.store
        let index = try #require(store.movies.firstIndex { $0.id == fixture.unknownID })
        var film = store.movies[index]
        film.tmdbId = 42
        film.title = "Lichtspiele"
        film.year = "2025"
        film.posterPath = "/local-poster.png"
        film.tmdbRating = 7
        store.movies[index] = film
        store.persistence.flushPendingWritesForTesting()
        let stored = try #require(store.movies.first { $0.id == fixture.unknownID })
        try #require(stored == film && stored.watchedDate == nil, "\(label) TMC_DETAIL:persistence")

        let collection = MovieSearchCollection(store: store, userStore: fixture.users)
        let client = MovieDetailThemeTestClient(backdrop: backdrop)
        let coordinator = client.coordinator()
        let result = TMDbMovieResult(id: 42, title: film.title, release_date: "2025-01-01",
                                     vote_average: 7, poster_path: film.posterPath)
        let page = NavigationStack {
            Group {
                if origin == "search" {
                    SearchResultDetailView(
                        result: result, collection: collection, context: collection.currentContext,
                        loadCoordinator: coordinator
                    )
                } else {
                    MovieDetailView(movie: fixture.binding(fixture.unknownID), isBacklog: false,
                        draftStore: fixture.drafts, uiDefaults: fixture.resources.defaults,
                        loadCoordinator: coordinator, personalInfoEditor: fixture.editor)
                }
            }
            .overlay { MovieDetailThemeTestMarker(client: client) }
        }
        .movieClubAppearance(display)
        .environmentObject(store)
        .environmentObject(fixture.users)
        .environmentObject(fixture.feedback)
        .environment(\.cachedImageClient, client.images)
        let host = try SettledHostingWindow(rootView: page)
        defer { host.close() }
        try await host.show()
        try await client.waitForSurface(.redCarpet, in: host, label: label)
        let identity = try #require(client.identity)
        try await dataSafetyEventually("\(label) TMC_DETAIL:metadata") {
            coordinator.details?.id == 42 && !coordinator.isLoadingDetails
        }
        try await dataSafetyEventually("\(label) TMC_DETAIL:providers") {
            coordinator.didLoadWatchProviders && !coordinator.isLoadingWatchProviders
        }
        try await client.waitForImage(client.poster, label: "\(label) TMC_DETAIL:poster")
        let role = backdrop ? "TMC_DETAIL:backdrop" : "TMC_DETAIL:fallback"
        try await client.waitForImage(backdrop ? client.scene : client.fallback, label: "\(label) \(role)")

        let load = coordinator.fullLoadRequestID
        let region = coordinator.providersRequestID
        let images = client.imageStarts
        let loading = client.loading
        let completed = client.completed
        let terminal: CachedImageState = backdrop ? .success : .failure
        #expect(client.imageStates.allSatisfy { $0 == terminal }, "\(label) TMC_DETAIL:imageState")
        let movies = store.movies
        let revision = store.libraryRevision
        let pending = try store.movieDirtyJournal.entriesStrict(groupId: nil)
        try #require(client.details == 1, "\(label) TMC_DETAIL:metadata")
        try #require(client.providers == 1, "\(label) TMC_DETAIL:providers")
        for preset in [DisplaySettings.AppearancePreset.driveIn, .redCarpet] {
            display.applyPreset(preset)
            let expected: AppearanceSurfaceStyle = preset == .driveIn ? .driveIn : .redCarpet
            let step = "\(label) TMC_DETAIL:\(expected.rawValue)"
            try await client.waitForSurface(expected, in: host, label: label)
            #expect(host.appearances == 1 && host.departures == 0, "\(step) TMC_DETAIL:appearance")
            #expect(client.identity == identity, "\(step) TMC_DETAIL:identity")
            #expect(coordinator.fullLoadRequestID == load, "\(step) TMC_DETAIL:reload")
            #expect(coordinator.providersRequestID == region, "\(step) TMC_DETAIL:providers")
            #expect(client.details == 1 && client.providers == 1, "\(step) TMC_DETAIL:metadata")
            #expect(client.loading == loading, "\(step) TMC_DETAIL:cache")
            #expect(client.imageStarts == images, "\(step) TMC_DETAIL:imageStart")
            #expect(client.completed == completed, "\(step) TMC_DETAIL:completion")
            #expect(store.libraryRevision == revision && store.movies == movies, "\(step) TMC_DETAIL:revision")
            let currentFilm = try #require(store.movies.first { $0.id == fixture.unknownID })
            #expect(currentFilm.watchedDate == nil, "\(step) TMC_DETAIL:date")
            let current = try store.movieDirtyJournal.entriesStrict(groupId: nil)
            #expect(current == pending, "\(step) TMC_DETAIL:persistence")
            #expect(fixture.transport.calls == 0, "\(step) TMC_DETAIL:transport")
        }
    }
}
#endif
