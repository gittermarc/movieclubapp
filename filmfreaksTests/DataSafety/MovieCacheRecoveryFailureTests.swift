import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryFailureTests {
    @Test func failedCheckpointCommitRollsBackBothCacheFilesWithoutChangingToken() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "failed-token-commit"
        let original = Movie(title: "Ursprünglicher Bestand", year: "2024")
        let backlog = Movie(title: "Ursprünglicher Backlog", year: "2025")
        try fixture.seed(groupID: group, watched: [original], backlog: [backlog])
        fixture.loader.entries = [CloudMovieEntry(movie: Movie(title: "Cloud-Fassung", year: "2026"), isBacklog: false)]
        fixture.loader.commitError = CacheRecoveryTestLoader.Failure.checkpointCommit
        let store = fixture.makeStore(groupID: group)
        let watchedBytes = try fixture.bytes(kind: .watchedMovies, groupID: group)
        let backlogBytes = try fixture.bytes(kind: .backlogMovies, groupID: group)
        let token = fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group))

        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        guard case .failed = store.movieCacheRecoveryState else {
            Issue.record("Ein fehlgeschlagener Checkpoint darf nicht als erfolgreiche Reparatur erscheinen."); return
        }
        #expect(store.movies == [original])
        #expect(store.backlogMovies == [backlog])
        #expect(try fixture.bytes(kind: .watchedMovies, groupID: group) == watchedBytes)
        #expect(try fixture.bytes(kind: .backlogMovies, groupID: group) == backlogBytes)
        #expect(fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group)) == token)
        #expect(fixture.loader.committedGroups.isEmpty)
        #expect(fixture.makeStore(groupID: group).movies == [original])
    }

    @Test func damagedCacheCanBeRebuiltAndItsExactOriginalBytesRemainBackedUp() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "damaged-cache"
        try fixture.seed(groupID: group, watched: [])
        let damaged = Data("{unvollständige ursprungsdatei".utf8)
        let watchedURL = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: group)
        try damaged.write(to: watchedURL)
        let remote = Movie(title: "Vollständig geladen", year: "2026")
        fixture.loader.entries = [CloudMovieEntry(movie: remote, isBacklog: false)]
        let store = fixture.makeStore(groupID: group)
        #expect(store.cacheLoadErrors[store.groupKey(group)] != nil)

        // A failed read cannot become an accepted empty write before repair.
        store.movies = [Movie(title: "Nicht übernehmen", year: "2020")]
        fixture.persistence.flushPendingWritesForTesting()
        #expect(try Data(contentsOf: watchedURL) == damaged)
        await store.prepareMovieCacheRecovery()
        #expect(try Data(contentsOf: watchedURL) == damaged)
        store.applyMovieCacheRecovery()

        guard case .completed(let backup) = store.movieCacheRecoveryState else {
            Issue.record("Eine beschädigte Cachedatei muss aus einem vollständigen Abruf reparierbar sein."); return
        }
        #expect(store.movies == [remote])
        #expect(store.cacheLoadErrors[store.groupKey(group)] == nil)
        #expect(try Data(contentsOf: backup.appendingPathComponent("original/movies_watched.json")) == damaged)
        #expect(fixture.makeStore(groupID: group).movies == [remote])
    }

    @Test func malformedMovieJournalBlocksMutationAndFullReadWithoutOverwritingEvidence() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "unknown-movie-journal"
        let original = Movie(title: "Erhaltener Film", year: "2025")
        try fixture.seed(groupID: group, watched: [original])
        let before = try fixture.bytes(kind: .watchedMovies, groupID: group)
        let damaged = Data("{unbekanntes journalformat".utf8)
        try damaged.write(to: fixture.movieJournalURL(group))
        let store = fixture.makeStore(groupID: group)
        store.movies = []
        store.backlogMovies = [Movie(title: "Nicht speichern", year: "2026")]
        fixture.persistence.flushPendingWritesForTesting()
        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        guard case .failed = store.movieCacheRecoveryState else {
            Issue.record("Ein unlesbares Journal darf nicht als leere Absichtsliste gelten."); return
        }
        #expect(try fixture.bytes(kind: .watchedMovies, groupID: group) == before)
        #expect(try Data(contentsOf: fixture.movieJournalURL(group)) == damaged)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(fixture.loader.committedGroups.isEmpty)
    }

    @Test func unsupportedRatingJournalVersionBlocksRepairWithoutReplacingIt() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "unknown-rating-journal"
        let original = Movie(title: "Unverändert", year: "2025")
        try fixture.seed(groupID: group, watched: [original])
        let damaged = try JSONSerialization.data(withJSONObject: ["version": 9, "groupId": group, "entries": []])
        let journalURL = fixture.ratingJournal.journalURL(groupId: group)
        try damaged.write(to: journalURL)
        let store = fixture.makeStore(groupID: group)
        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        guard case .failed = store.movieCacheRecoveryState else {
            Issue.record("Eine unbekannte Ratingjournal-Version muss die Reparatur abbrechen."); return
        }
        #expect(store.movies == [original])
        #expect(try fixture.persistence.loadMoviesStrict(groupId: group) == [original])
        #expect(try Data(contentsOf: journalURL) == damaged)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(fixture.loader.committedGroups.isEmpty)
    }
}
