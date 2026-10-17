import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudJournalDiscoveryTests {
    @Test func discoversGroupsAbsentFromKnownGroupAndContextLists() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let unknown = try RatingJournalTestFixtures.upsert(groupId: "nicht/mehr bekannt % 2026")
        let local = try RatingJournalTestFixtures.upsert(groupId: nil)
        let namedDefault = try RatingJournalTestFixtures.upsert(groupId: "default")
        for mutation in [unknown, local, namedDefault] {
            try journal.upsert(RatingJournalEntry(mutation: mutation))
        }

        let restarted = RatingCloudDirtyJournal(rootURL: directory.url)
        let discovered = try restarted.storedGroupIDs()
        var restored: [RatingCloudMutation] = []
        for groupId in discovered {
            restored.append(contentsOf: try restarted.entries(groupId: groupId).map(\.mutation))
        }

        #expect(Set(discovered) == Set([unknown.key.groupId, nil, "default"]))
        #expect(Set(restored.map(\.id)) == Set([unknown.id, local.id, namedDefault.id]))
    }

    @Test func corruptGroupRemainsDiscoverableWithoutHidingHealthyGroup() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let healthy = try RatingJournalTestFixtures.upsert(groupId: "healthy")
        try journal.upsert(RatingJournalEntry(mutation: healthy))
        let corruptURL = journal.journalURL(groupId: "corrupt")
        let damaged = Data("{broken-journal".utf8)
        try FoundationRatingJournalFileSystem().writeAtomically(damaged, to: corruptURL)

        let discovered = try journal.storedGroupIDs()
        var restored: [RatingCloudMutation] = []
        var failedGroups: [String?] = []
        for groupId in discovered {
            do { restored.append(contentsOf: try journal.entries(groupId: groupId).map(\.mutation)) }
            catch { failedGroups.append(groupId) }
        }

        #expect(Set(discovered) == Set(["corrupt", "healthy"]))
        #expect(restored == [healthy])
        #expect(failedGroups == ["corrupt"])
        let unchanged = try Data(contentsOf: corruptURL)
        #expect(unchanged == damaged)
    }

    @Test func mismatchedPayloadDoesNotRouteDiscoveryIntoDifferentContext() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let mutation = try RatingJournalTestFixtures.upsert(groupId: "actual-context")
        try RatingJournalTestFixtures.writePayload(
            entries: [RatingJournalEntry(mutation: mutation)], groupId: "actual-context",
            to: journal.journalURL(groupId: "directory-context")
        )

        let discovered = try journal.storedGroupIDs()

        #expect(discovered == ["directory-context"])
        #expect(throws: RatingJournalError.groupMismatch) { try journal.entries(groupId: "directory-context") }
    }

    @Test func movieCacheDirectoriesWithoutRatingJournalAreExcluded() throws {
        let directory = try TemporaryDirectory()
        let groupDirectory = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: "movie-only")
        try FileManager.default.createDirectory(at: groupDirectory, withIntermediateDirectories: true)
        try Data("[]".utf8).write(to: groupDirectory.appendingPathComponent("movies_watched.json"))
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)

        let discovered = try journal.storedGroupIDs()

        #expect(discovered.isEmpty)
    }

    @Test func absentStorageRootHasNoDiscoveredGroups() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url.appendingPathComponent("not-created"))

        let discovered = try journal.storedGroupIDs()

        #expect(discovered.isEmpty)
    }
}
