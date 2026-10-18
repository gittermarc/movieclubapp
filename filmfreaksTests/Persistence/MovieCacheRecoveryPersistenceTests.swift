import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryPersistenceTests {
    @Test func recoveryDrainsAcceptedWritesAndKeepsVerbatimGroupBackup() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600
        )
        let group = "recovery-a"
        let old = Movie(title: "Vor Reparatur", year: "2025")
        let remote = Movie(title: "Vollständig geladen", year: "2026")
        let member = User(name: "Testmitglied")
        persistence.saveMovies([old], groupId: group)
        persistence.saveBacklogMovies([old], groupId: group)
        persistence.saveUsers([member], groupId: group)
        let groupDirectory = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let journalURL = groupDirectory.appendingPathComponent("movie_cloud_dirty_journal.json")
        let journal = Data("unverändertes Journal".utf8)
        try journal.write(to: journalURL)
        let draftsDirectory = groupDirectory.appendingPathComponent("rating_drafts", isDirectory: true)
        try FileManager.default.createDirectory(at: draftsDirectory, withIntermediateDirectories: true)
        let draft = Data("unveränderter Entwurf".utf8)
        try draft.write(to: draftsDirectory.appendingPathComponent("draft.json"))
        let metadata = Data("gesicherte Tokens und Baseline".utf8)

        let backup = try persistence.replaceMovieCachesForRecovery(
            watched: [remote], backlog: [], groupId: group, metadata: metadata
        )
        persistence.flushPendingWritesForTesting()
        let restarted = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let watched = try restarted.loadMoviesStrict(groupId: group)
        let backlog = try restarted.loadBacklogMoviesStrict(groupId: group)
        let original = backup.appendingPathComponent("original", isDirectory: true)
        let backedUpWatched = try JSONDecoder().decode(
            [Movie].self, from: Data(contentsOf: original.appendingPathComponent("movies_watched.json"))
        )
        let backedUpUsers = try JSONDecoder().decode(
            [User].self, from: Data(contentsOf: original.appendingPathComponent("users.json"))
        )

        #expect(watched == [remote])
        #expect(backlog.isEmpty)
        #expect(restarted.loadUsers(groupId: group) == [member])
        #expect(backedUpWatched == [old])
        #expect(backedUpUsers == [member])
        #expect(try Data(contentsOf: backup.appendingPathComponent("sync-metadata.data")) == metadata)
        #expect(try Data(contentsOf: original.appendingPathComponent("movie_cloud_dirty_journal.json")) == journal)
        #expect(try Data(contentsOf: journalURL) == journal)
        #expect(try Data(contentsOf: original.appendingPathComponent("rating_drafts/draft.json")) == draft)
        #expect(try Data(contentsOf: draftsDirectory.appendingPathComponent("draft.json")) == draft)
    }

    @Test func failedSecondCacheWriteRestoresBothOriginalBytesAndKeepsOtherGroup() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = RecoveryFaultFileAccess()
        let persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, fileAccess: disk
        )
        let old = Movie(title: "Erhalten", year: "2025")
        let replacement = Movie(title: "Nicht übernommen", year: "2026")
        try persistence.saveMoviesImmediately([old], groupId: "a")
        try persistence.saveBacklogMoviesImmediately([old], groupId: "a")
        try persistence.saveMoviesImmediately([old], groupId: "b")
        let watchedURL = persistence.fileURLForTesting(kind: .watchedMovies, groupId: "a")
        let backlogURL = persistence.fileURLForTesting(kind: .backlogMovies, groupId: "a")
        let originalWatched = try Data(contentsOf: watchedURL)
        let originalBacklog = try Data(contentsOf: backlogURL)
        disk.failOnce(at: backlogURL)

        #expect(throws: RecoveryFaultFileAccess.Failure.self) {
            try persistence.replaceMovieCachesForRecovery(watched: [replacement], backlog: [], groupId: "a")
        }

        #expect(try Data(contentsOf: watchedURL) == originalWatched)
        #expect(try Data(contentsOf: backlogURL) == originalBacklog)
        #expect(try persistence.loadMoviesStrict(groupId: "b") == [old])
        #expect(try persistence.loadMoviesStrict(groupId: "a") == [old])
        #expect(try persistence.loadBacklogMoviesStrict(groupId: "a") == [old])
    }

    @Test func interruptedRollbackBlocksWritesUntilRestartRestoresThePair() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = RecoveryFaultFileAccess()
        let persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600, fileAccess: disk
        )
        let original = Movie(title: "Ursprünglicher Bestand", year: "2025")
        let replacement = Movie(title: "Teilweise geschrieben", year: "2026")
        try persistence.saveMoviesImmediately([original], groupId: "a")
        try persistence.saveBacklogMoviesImmediately([original], groupId: "a")
        let backlogURL = persistence.fileURLForTesting(kind: .backlogMovies, groupId: "a")
        disk.failOnce(at: backlogURL, blockSubsequentWrites: true)

        #expect(throws: MovieCacheRecoveryPersistenceError.self) {
            try persistence.replaceMovieCachesForRecovery(watched: [replacement], backlog: [], groupId: "a")
        }
        #expect(throws: (any Error).self) { try persistence.loadMoviesStrict(groupId: "a") }
        #expect(throws: (any Error).self) { try persistence.saveMoviesImmediately([], groupId: "a") }
        persistence.saveMovies([], groupId: "a")
        persistence.flushPendingWritesForTesting()

        // A fresh process uses the same durable files, without the injected fault.
        let restarted = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        #expect(try restarted.loadBacklogMoviesStrict(groupId: "a") == [original])
        #expect(try restarted.loadMoviesStrict(groupId: "a") == [original])
        let groupDirectory = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: "a")
        #expect(!FileManager.default.fileExists(
            atPath: groupDirectory.appendingPathComponent(MovieCacheRecoveryTransaction.markerFileName).path
        ))
    }

    @Test func rollbackPreservesAnOriginallyMissingCacheInsteadOfCreatingAnEmptyFile() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = RecoveryFaultFileAccess()
        let persistence = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults, fileAccess: disk)
        let movie = Movie(title: "Vorhandener Backlog", year: "2025")
        try persistence.saveBacklogMoviesImmediately([movie], groupId: "a")
        let watchedURL = persistence.fileURLForTesting(kind: .watchedMovies, groupId: "a")
        let backlogURL = persistence.fileURLForTesting(kind: .backlogMovies, groupId: "a")
        disk.failOnce(at: backlogURL)

        #expect(throws: RecoveryFaultFileAccess.Failure.self) {
            try persistence.replaceMovieCachesForRecovery(watched: [movie], backlog: [], groupId: "a")
        }

        #expect(!FileManager.default.fileExists(atPath: watchedURL.path))
        #expect(try persistence.loadBacklogMoviesStrict(groupId: "a") == [movie])
    }

    @Test func invalidRecoveryCheckpointPreservesBothCachesAndRejectsWrites() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let persistence = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let old = Movie(title: "Gesicherter Bestand", year: "2025")
        try persistence.saveMoviesImmediately([old], groupId: "a")
        let watchedURL = persistence.fileURLForTesting(kind: .watchedMovies, groupId: "a")
        let original = try Data(contentsOf: watchedURL)
        let markerURL = watchedURL.deletingLastPathComponent()
            .appendingPathComponent(MovieCacheRecoveryTransaction.markerFileName)
        let damaged = Data("{unterbrochener-checkpoint".utf8)
        try damaged.write(to: markerURL)

        #expect(throws: MovieCacheRecoveryPersistenceError.self) { try persistence.loadMoviesStrict(groupId: "a") }
        #expect(throws: MovieCacheRecoveryPersistenceError.self) { try persistence.saveMoviesImmediately([], groupId: "a") }

        #expect(try Data(contentsOf: watchedURL) == original)
        #expect(try Data(contentsOf: markerURL) == damaged)
    }

    @Test func successfulRepairBacksUpCorruptOriginalWithoutDecodingIt() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let persistence = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let watchedURL = persistence.fileURLForTesting(kind: .watchedMovies, groupId: "a")
        let damaged = Data("{unlesbare-alte-filmliste".utf8)
        try damaged.write(to: watchedURL)
        let remote = Movie(title: "Vollständig aus Cloud geladen", year: "2026")

        let backup = try persistence.replaceMovieCachesForRecovery(watched: [remote], backlog: [], groupId: "a")

        #expect(try persistence.loadMoviesStrict(groupId: "a") == [remote])
        #expect(try Data(contentsOf: backup.appendingPathComponent("original/movies_watched.json")) == damaged)
    }

    @Test func failedPostWriteCheckpointCanRestoreOnlyTheOriginalCaches() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let persistence = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)
        let old = Movie(title: "Ursprünglich", year: "2025")
        let remote = Movie(title: "Vorläufig ersetzt", year: "2026")
        try persistence.saveMoviesImmediately([old], groupId: "a")
        try persistence.saveBacklogMoviesImmediately([old], groupId: "a")
        let backup = try persistence.replaceMovieCachesForRecovery(watched: [remote], backlog: [], groupId: "a")
        let journalURL = GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: "a")
        let currentJournal = Data("weiterhin geschützte Schreibabsichten".utf8)
        try currentJournal.write(to: journalURL)

        try persistence.rollbackMovieCacheRecovery(backupDirectory: backup, groupId: "a")

        #expect(try persistence.loadMoviesStrict(groupId: "a") == [old])
        #expect(try persistence.loadBacklogMoviesStrict(groupId: "a") == [old])
        #expect(try Data(contentsOf: journalURL) == currentJournal)
        #expect(throws: MovieCacheRecoveryPersistenceError.self) {
            try persistence.rollbackMovieCacheRecovery(backupDirectory: backup, groupId: "b")
        }
    }

    @Test func rollbackRefusesToOverwriteANewerAcceptedDeferredChange() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600
        )
        let old = Movie(title: "Alt", year: "2025")
        let remote = Movie(title: "Repariert", year: "2026")
        var changed = remote
        changed.title = "Nach Reparatur bearbeitet"
        try persistence.saveMoviesImmediately([old], groupId: "a")
        let backup = try persistence.replaceMovieCachesForRecovery(watched: [remote], backlog: [], groupId: "a")
        persistence.saveMovies([changed], groupId: "a")

        #expect(throws: MovieCacheRecoveryPersistenceError.self) {
            try persistence.rollbackMovieCacheRecovery(backupDirectory: backup, groupId: "a")
        }
        #expect(try persistence.loadMoviesStrict(groupId: "a") == [changed])
    }

    @Test func legacyMigrationNeverReplacesAnUnreadableExistingOriginal() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let group = "migration-a"
        defaults.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let legacyMovie = Movie(title: "Veraltete Legacy-Sicherung", year: "2025")
        defaults.defaults.set(
            try JSONEncoder().encode([legacyMovie]), forKey: GroupScopedStorage.UserDefaultsKey.legacyMovies
        )
        defaults.defaults.set(
            try JSONEncoder().encode([legacyMovie]), forKey: GroupScopedStorage.UserDefaultsKey.legacyBacklogMovies
        )
        defaults.defaults.set(
            try JSONEncoder().encode([User(name: "Legacy-Mitglied")]),
            forKey: GroupScopedStorage.UserDefaultsKey.legacyUsersV1
        )
        let groupDirectory = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        try FileManager.default.createDirectory(at: groupDirectory, withIntermediateDirectories: true)
        let damaged = Data("{vorhandene-unlesbare-originaldatei".utf8)
        for name in ["movies_watched.json", "movies_backlog.json", "users.json"] {
            try damaged.write(to: groupDirectory.appendingPathComponent(name))
        }

        let persistence = PersistenceManager(baseDir: directory.url, userDefaults: defaults.defaults)

        #expect(throws: (any Error).self) { try persistence.loadMoviesStrict(groupId: group) }
        #expect(throws: (any Error).self) { try persistence.loadBacklogMoviesStrict(groupId: group) }
        for name in ["movies_watched.json", "movies_backlog.json", "users.json"] {
            #expect(try Data(contentsOf: groupDirectory.appendingPathComponent(name)) == damaged)
        }
    }

    @Test func failedDeferredWriteRemainsAvailableToTheNextStrictCheckpoint() throws {
        let directory = try TemporaryDirectory()
        let defaults = try TestUserDefaultsSuite()
        let disk = PersistenceCheckpointTestFileAccess()
        let persistence = PersistenceManager(
            baseDir: directory.url, userDefaults: defaults.defaults, debounceSeconds: 600, fileAccess: disk
        )
        let accepted = Movie(title: "Angenommene lokale Änderung", year: "2026")
        persistence.saveMovies([accepted], groupId: "a")
        disk.failWrites = true
        persistence.flushPendingWritesForTesting()
        disk.failWrites = false

        #expect(try persistence.loadMoviesStrict(groupId: "a") == [accepted])
    }
}

nonisolated private final class RecoveryFaultFileAccess: PersistenceFileAccess, @unchecked Sendable {
    nonisolated enum Failure: Error { case injectedWrite }
    private let base = AtomicPersistenceFileAccess()
    private let lock = NSLock()
    private var failureURL: URL?
    private var blockAfterFailure = false
    private var blocked = false

    func failOnce(at url: URL, blockSubsequentWrites: Bool = false) {
        lock.withLock {
            failureURL = url
            blockAfterFailure = blockSubsequentWrites
        }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        let shouldFail = lock.withLock {
            if blocked { return true }
            guard failureURL == url else { return false }
            failureURL = nil
            blocked = blockAfterFailure
            return true
        }
        if shouldFail { throw Failure.injectedWrite }
        try base.writeDataAtomically(data, to: url)
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        try base.removeDirectoryIfPresent(at: url)
    }
}
