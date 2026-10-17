import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingBootstrapIntegrationTests {
    @Test(arguments: [true, false])
    func bootstrapUsesCurrentRatingAfterAcknowledgementDuringItsFirstMovieFetch(deleteRating: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        var original = fixture.movie
        original.ratings = [fixture.rating("Vor Fetchstart")]
        try fixture.persistence.saveMoviesImmediately([original], groupId: nil)
        fixture.loader.holdMovies = true
        let emptyMovies = MovieStoreCloudMovieSnapshot(entries: [], deletedMovieIDs: [], isFullSnapshot: true)
        let store = fixture.makeStore()
        let refresh = Task { await store.loadFromCloud() }
        try await ratingCoordinatorEventually { fixture.loader.requestedGroups.count == 1 }

        let result: MovieRatingSaveResult
        if deleteRating {
            result = await store.deleteRating(for: original.id, reviewerId: fixture.reviewerID)
        } else {
            result = await store.upsertRating(for: original.id, rating: fixture.rating("Nach Fetchstart bestätigt"))
        }
        #expect(result == .savedPendingSync)
        fixture.network.online = true
        try await fixture.flush(store)
        #expect(store.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.count == 1)

        fixture.loader.finishMovies(emptyMovies)
        await refresh.value

        #expect(store.movies.map(\.id) == [original.id])
        #expect(fixture.loader.uploadedMovies.count == 1)
        let uploaded = try #require(fixture.loader.uploadedMovies.first)
        #expect(uploaded.allSatisfy { $0.movie.ratings.isEmpty })
        if deleteRating {
            let ratings = try #require(store.movies.first).ratings
            #expect(ratings.isEmpty)
            #expect(store.pendingRatingChangesCount == 0)
            let durable = try fixture.journal.entries(groupId: nil)
            #expect(durable.isEmpty)
            #expect(fixture.cloud.sent.map(\.operation) == [.delete])
        } else {
            #expect(fixture.comment(in: store) == "Nach Fetchstart bestätigt")
            let pending = try fixture.pending(store)
            #expect(pending.allSatisfy { $0.mutation.rating?.comment == "Nach Fetchstart bestätigt" })
        }
    }

    @Test func ratingAcknowledgementBeforeFirstMovieRefreshDoesNotPretendToHaveAMovieBaseline() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let first = fixture.makeStore()
        _ = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Vor erstem Movie-Fetch"))
        fixture.network.online = true
        try await fixture.flush(first)
        #expect(first.pendingRatingChangesCount == 0)
        let baselineKey = GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(
            groupId: nil, suffix: "hasCloudBaseline"
        )
        #expect(!fixture.defaults.bool(forKey: baselineKey))
        fixture.network.online = false
        let restarted = fixture.makeStore()
        #expect(!fixture.defaults.bool(forKey: baselineKey))
        fixture.loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: [], deletedMovieIDs: [], isFullSnapshot: true
        )
        fixture.network.online = true

        await restarted.loadFromCloud()

        #expect(restarted.movies.map(\.id) == [fixture.movie.id])
        #expect(fixture.comment(in: restarted) == "Vor erstem Movie-Fetch")
        #expect(fixture.loader.uploadedMovies.count == 1)
        #expect(fixture.defaults.bool(forKey: baselineKey))
    }

    @Test func journalDiscoveryRestoresPendingWorkEvenAfterTheGroupLeavesTheKnownGroupsList() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "previous-group")
        defer { fixture.cleanup() }
        let first = fixture.makeStore()
        _ = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Ursprünglicher Gruppenkontext"))
        first.leaveCurrentGroup()
        first.ratingSyncCoordinator?.cancelScheduledFlush()
        #expect(first.knownGroups.allSatisfy { $0.id != "previous-group" })

        let restarted = fixture.makeStore()
        let restored = try fixture.pending(restarted, groupId: "previous-group")
        #expect(restored.count == 1)
        #expect(restarted.pendingRatingChangesCount == 0)
        fixture.network.online = true
        try await fixture.flush(restarted)

        #expect(fixture.cloud.sent.count == 1)
        #expect(fixture.cloud.sent.first?.key.groupId == "previous-group")
        let cache = try fixture.persistence.loadMoviesStrict(groupId: "previous-group")
        #expect(cache.first?.ratings.first?.comment == "Ursprünglicher Gruppenkontext")
        #expect(restarted.currentGroupId == nil)
        #expect(restarted.movies.isEmpty)
    }
}
