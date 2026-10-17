import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersistenceDurableCheckpointTests {
    @Test func durableWatchedSnapshotSurvivesOldDebounceAndRestart() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600)
        let old = Movie(title: "Alter Stand", year: "2025", tmdbRating: 7, ratings: [], posterPath: nil)
        var current = old
        current.ratings = [Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [:], comment: "Offline gespeichert")]
        manager.saveMovies([old], groupId: "group-a")

        try manager.saveMoviesImmediately([current], groupId: "group-a")
        manager.flushPendingWritesForTesting()
        let restarted = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let restored = try restarted.loadMoviesStrict(groupId: "group-a")

        #expect(restored == [current])
        #expect(manager.rootURL == directory.url)
    }

    @Test func backlogCheckpointDoesNotCancelOtherGroupOrWatchedWrite() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600)
        let old = Movie(title: "Backlog alt", year: "2025", tmdbRating: nil, ratings: [], posterPath: nil)
        var new = old
        new.title = "Backlog neu"
        manager.saveBacklogMovies([old], groupId: nil)
        manager.saveMovies([old], groupId: "group-a")
        manager.saveBacklogMovies([old], groupId: "group-b")

        try manager.saveBacklogMoviesImmediately([new], groupId: nil)
        manager.flushPendingWritesForTesting()
        let local = try manager.loadBacklogMoviesStrict(groupId: nil)
        let watched = try manager.loadMoviesStrict(groupId: "group-a")
        let other = try manager.loadBacklogMoviesStrict(groupId: "group-b")

        #expect(local == [new])
        #expect(watched == [old])
        #expect(other == [old])
    }

    @Test func strictLoadDistinguishesMissingAndCorruptCacheWithoutReset() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let absent = try manager.loadMoviesStrict(groupId: "missing")
        #expect(absent.isEmpty)
        let url = manager.fileURLForTesting(kind: .watchedMovies, groupId: "corrupt")
        let damaged = Data("{damaged-movie-cache".utf8)
        try damaged.write(to: url)

        #expect(throws: (any Error).self) { try manager.loadMoviesStrict(groupId: "corrupt") }
        let preserved = try Data(contentsOf: url)
        #expect(preserved == damaged)
    }

    @Test func immediateWriteFailureIsThrownAndKeepsLastDurableSnapshot() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = PersistenceCheckpointTestFileAccess()
        let manager = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults,
            debounceSeconds: 600, fileAccess: disk
        )
        let old = Movie(title: "Gesichert", year: "2025", tmdbRating: nil, ratings: [], posterPath: nil)
        try manager.saveMoviesImmediately([old], groupId: "group-a")
        // Isolate the failed checkpoint. Retaining a separate accepted deferred
        // write is covered by PersistenceStrictReadCheckpointTests.
        disk.failWrites = true

        #expect(throws: PersistenceCheckpointTestFileAccess.Failure.self) {
            try manager.saveMoviesImmediately([], groupId: "group-a")
        }
        let durableDuringFailure = manager.loadMovies(groupId: "group-a")
        #expect(durableDuringFailure == [old])

        disk.failWrites = false
        manager.flushPendingWritesForTesting()
        let restarted = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let restored = try restarted.loadMoviesStrict(groupId: "group-a")
        #expect(restored == [old])
    }

    @Test func deletingGroupInvalidatesOnlyItsDeferredWrites() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600)
        let movie = Movie(title: "Bleibt erhalten", year: "2025", tmdbRating: nil, ratings: [], posterPath: nil)
        manager.saveMovies([movie], groupId: "group")
        manager.saveMovies([movie], groupId: "group-other")

        manager.deleteGroupData(groupId: "group")
        manager.flushPendingWritesForTesting()

        #expect(manager.loadMovies(groupId: "group").isEmpty)
        #expect(manager.loadMovies(groupId: "group-other") == [movie])
    }
}
