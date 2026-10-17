import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersistenceStrictReadCheckpointTests {
    @Test func failedImmediateCheckpointKeepsPreviouslyScheduledSnapshot() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = PersistenceCheckpointTestFileAccess()
        let manager = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600, fileAccess: disk
        )
        let accepted = Movie(title: "Vorherige lokale Änderung", year: "2025")
        manager.saveMovies([accepted], groupId: nil)
        disk.failWrites = true

        #expect(throws: PersistenceCheckpointTestFileAccess.Failure.self) {
            try manager.saveMoviesImmediately([], groupId: nil)
        }
        disk.failWrites = false
        let recovered = try manager.loadMoviesStrict(groupId: nil)

        #expect(recovered == [accepted])
    }

    @Test func strictReadDrainsNewerDeferredMetadataBeforeAcknowledgementCheckpoint() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600)
        let old = Movie(title: "Alter Titel", year: "2025")
        try manager.saveMoviesImmediately([old], groupId: "inactive")
        var edited = old
        edited.title = "Inzwischen geänderter Titel"
        manager.saveMovies([edited], groupId: "inactive")

        var checkpoint = try manager.loadMoviesStrict(groupId: "inactive")
        checkpoint[0].ratings = [Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [:], comment: "Bestätigt")]
        try manager.saveMoviesImmediately(checkpoint, groupId: "inactive")
        manager.flushPendingWritesForTesting()

        let restored = try manager.loadMoviesStrict(groupId: "inactive")
        #expect(restored == checkpoint)
        #expect(restored.first?.title == edited.title)
    }

    @Test func failedStrictDrainThrowsAndRetainsDeferredSnapshotForRecovery() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = PersistenceCheckpointTestFileAccess()
        let manager = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600, fileAccess: disk
        )
        let old = Movie(title: "Gesicherter Titel", year: "2025")
        try manager.saveMoviesImmediately([old], groupId: "inactive")
        var edited = old
        edited.title = "Neuester Titel"
        manager.saveMovies([edited], groupId: "inactive")
        disk.failWrites = true

        #expect(throws: PersistenceCheckpointTestFileAccess.Failure.self) {
            try manager.loadMoviesStrict(groupId: "inactive")
        }
        #expect(manager.loadMovies(groupId: "inactive") == [old])
        disk.failWrites = false
        let recovered = try manager.loadMoviesStrict(groupId: "inactive")

        #expect(recovered == [edited])
    }

    @Test func strictBacklogDrainKeepsOtherPathsDeferred() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let manager = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600)
        let movie = Movie(title: "Nur dieser Pfad", year: "2025")
        manager.saveBacklogMovies([movie], groupId: "group-a")
        manager.saveMovies([movie], groupId: "group-a")
        manager.saveBacklogMovies([movie], groupId: "group-b")

        let current = try manager.loadBacklogMoviesStrict(groupId: "group-a")

        #expect(current == [movie])
        #expect(manager.loadMovies(groupId: "group-a").isEmpty)
        #expect(manager.loadBacklogMovies(groupId: "group-b").isEmpty)
        manager.flushPendingWritesForTesting()
    }
}
