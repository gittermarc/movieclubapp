import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingRefreshIntegrationTests {
    @Test func olderFullCloudSnapshotCannotReplaceAPendingLocalRating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let saved = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Lokale Fassung"))
        #expect(saved == .savedPendingSync)
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [fixture.movie.id: [fixture.rating("Alter Serverstand")]],
            deletedKeys: [], isFullSnapshot: true
        )

        await store.loadFromCloud()

        #expect(fixture.comment(in: store) == "Lokale Fassung")
        #expect(store.pendingRatingChangesCount == 1)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func offlineDeleteSurvivesAnOlderFullRefreshAndRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let original = fixture.rating("Remote noch vorhanden")
        var seeded = fixture.movie
        seeded.ratings = [original]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let store = fixture.makeStore()
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [seeded.id: [original]], deletedKeys: [], isFullSnapshot: true
        )

        let result = await store.deleteRating(for: seeded.id, reviewerId: fixture.reviewerID)
        await store.loadFromCloud()

        #expect(result == .savedPendingSync)
        let ratings = try #require(store.movies.first).ratings
        #expect(ratings.isEmpty)
        let pending = try fixture.pending(store)
        #expect(pending.first?.mutation.operation == .delete)
        let restarted = fixture.makeStore()
        let restoredRatings = try #require(restarted.movies.first).ratings
        #expect(restoredRatings.isEmpty)
        #expect(restarted.pendingRatingChangesCount == 1)
    }

    @Test(arguments: [true, false])
    func actualRemoteRatingDeletionIsAppliedByFullAndDeltaQueries(fullSnapshot: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        var seeded = fixture.movie
        seeded.ratings = [fixture.rating("Remote gelöscht")]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let store = fixture.makeStore()
        let deleted: [(movieId: UUID, reviewerKey: String)] = fullSnapshot
            ? [] : [(movieId: seeded.id, reviewerKey: fixture.reviewerID.uuidString)]
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [:], deletedKeys: deleted, isFullSnapshot: fullSnapshot
        )

        await store.loadFromCloud()

        let ratings = try #require(store.movies.first).ratings
        #expect(ratings.isEmpty)
        let cached = try fixture.persistence.loadMoviesStrict(groupId: nil)
        let cachedRatings = try #require(cached.first).ratings
        #expect(cachedRatings.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func refreshStartedBeforeSaveCannotUndoAlreadyAcknowledgedLocalRating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let originalMovies = fixture.loader.movieSnapshot
        fixture.loader.holdMovies = true
        let refresh = Task { await store.loadFromCloud() }
        try await ratingCoordinatorEventually { fixture.loader.requestedGroups.count == 1 }
        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Nach Fetchstart gespeichert"))
        #expect(result == .savedPendingSync)
        fixture.network.online = true
        try await fixture.flush(store)
        #expect(store.pendingRatingChangesCount == 0)

        fixture.loader.finishMovies(originalMovies)
        await refresh.value

        #expect(fixture.comment(in: store) == "Nach Fetchstart gespeichert")
        let cached = try fixture.persistence.loadMoviesStrict(groupId: nil)
        #expect(cached.first?.ratings.first?.comment == "Nach Fetchstart gespeichert")
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func refreshStartedBeforeDeleteCannotRestoreAlreadyAcknowledgedDeletion() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        var seeded = fixture.movie
        seeded.ratings = [fixture.rating("Vor Löschung")]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [seeded.id: seeded.ratings], deletedKeys: [], isFullSnapshot: true
        )
        fixture.loader.holdMovies = true
        let store = fixture.makeStore()
        let refresh = Task { await store.loadFromCloud() }
        try await ratingCoordinatorEventually { fixture.loader.requestedGroups.count == 1 }
        let result = await store.deleteRating(for: seeded.id, reviewerId: fixture.reviewerID)
        #expect(result == .savedPendingSync)
        fixture.network.online = true
        try await fixture.flush(store)

        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        await refresh.value

        let ratings = try #require(store.movies.first).ratings
        #expect(ratings.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func removedMovieIsNotRecreatedByItsPendingRating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Film inzwischen entfernt"))
        fixture.defaults.set(true, forKey: GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(
            groupId: nil, suffix: "hasCloudBaseline"
        ))
        fixture.loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: [], deletedMovieIDs: [], isFullSnapshot: true
        )

        await store.loadFromCloud()

        #expect(store.movies.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
        #expect(fixture.loader.uploadedMovies.isEmpty)
        fixture.network.online = true
        try await fixture.flush(store)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.makeStore().movies.isEmpty)
    }

    @Test func failedRatingFetchKeepsThePreviousRatingInsteadOfTreatingItAsDeleted() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        var seeded = fixture.movie
        seeded.ratings = [fixture.rating("Nicht verloren")]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let store = fixture.makeStore()
        fixture.loader.ratingError = URLError(.networkConnectionLost)

        await store.loadFromCloud()

        #expect(fixture.comment(in: store) == "Nicht verloren")
        #expect(store.lastCloudSyncError != nil)
        #expect(fixture.loader.invalidatedGroups.isEmpty)
        #expect(fixture.loader.discardedGroups.count == 1)
    }
}
