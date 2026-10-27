import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieWatchedDateMetadataLifecycleTests {
    @Test func localMetadataLoadAndRefreshKeepUnknownDateAndExistingOutboxToken() async throws {
        let fixture = try MovieWatchedDateTestFixture()
        let gate = SnapshotBuildTestGate()
        defer { gate.release(); fixture.cleanup() }
        let movieIndex = try #require(fixture.store.movies.firstIndex { $0.id == fixture.unknownID })
        fixture.store.movies[movieIndex].tmdbId = 42
        fixture.store.movies[movieIndex].tmdbRating = 0
        fixture.store.persistence.flushPendingWritesForTesting()
        let original = fixture.store.movies
        let pending = try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil)
        let coordinator = coordinator(gate: gate)
        try await fixture.mount(fixture.unknownID, coordinator: coordinator)
        try await dataSafetyEventually("Der lokale Metadatenabruf wurde nicht gestartet.") { gate.hasStarted }
        let loadingMovie = try #require(fixture.store.movies.first { $0.id == fixture.unknownID })
        #expect(loadingMovie.watchedDate == nil)
        // The existing refresh boundary can publish the same domain snapshot.
        fixture.store.isApplyingCloudUpdate = true
        fixture.store.movies = original
        fixture.store.isApplyingCloudUpdate = false
        gate.release()
        try await dataSafetyEventually("Der lokale Metadatenabruf wurde nicht abgeschlossen.") {
            coordinator.details?.id == 42 && !coordinator.isLoadingDetails
        }
        #expect(fixture.store.movies == original)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil) == pending)
        fixture.store.persistence.flushPendingWritesForTesting()
        #expect(try fixture.store.persistence.loadMoviesStrict(groupId: nil) == original)
    }

    @Test func metadataStartedByOriginalLifecycleCannotPublishAfterGroupRoundTrip() async throws {
        let fixture = try MovieWatchedDateTestFixture()
        let gate = SnapshotBuildTestGate()
        defer { gate.release(); fixture.cleanup() }
        let movieIndex = try #require(fixture.store.movies.firstIndex { $0.id == fixture.unknownID })
        fixture.store.movies[movieIndex].tmdbId = 42
        fixture.store.movies[movieIndex].tmdbRating = 0
        fixture.store.persistence.flushPendingWritesForTesting()
        let original = fixture.store.movies
        let pending = try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil)
        let coordinator = coordinator(gate: gate)
        try await fixture.mount(fixture.unknownID, coordinator: coordinator)
        try await dataSafetyEventually("Der verzögerte lokale Metadatenabruf fehlt.") { gate.hasStarted }
        fixture.store.currentGroupId = "group-b"
        fixture.store.currentGroupId = nil
        gate.release()
        try await dataSafetyEventually("Der alte Metadatenauftrag wurde nicht beendet.") {
            gate.hasFinished && !coordinator.isLoadingDetails
        }
        #expect(coordinator.details == nil)
        // Journal replay removes and appends pending films. Array position is
        // not film identity; compare every full Movie while retaining duplicates.
        let actualByID = fixture.store.movies.sorted { $0.id.uuidString < $1.id.uuidString }
        let originalByID = original.sorted { $0.id.uuidString < $1.id.uuidString }
        #expect(actualByID == originalByID)
        let undated = try #require(fixture.store.movies.first { $0.id == fixture.unknownID })
        let dated = try #require(fixture.store.movies.first { $0.id == fixture.knownID })
        #expect(undated.watchedDate == nil)
        #expect(dated.watchedDate == fixture.oldDate)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil) == pending)
        #expect(fixture.transport.calls == 0)
    }

    private func coordinator(gate: SnapshotBuildTestGate) -> MovieDetailLoadCoordinator {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                await gate.wait()
                return TMDbMovieDetails(id: id, title: "Lokale Metadaten", vote_average: 0)
            },
            fetchMovieWatchProviders: { _, _ in nil }
        ))
        return MovieDetailLoadCoordinator(dependencies: .init(repository: repository, ingestPopularityFromCredits: { _, _ in }))
    }
}
