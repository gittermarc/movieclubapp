import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftPathResolverTests {
    private let group = "87F741F2-01DA-4652-86D9-77B887144511"
    private let lowerEntry = RatingDraftPathEntry.directory(device: 1, inode: 17)
    private let upperEntry = RatingDraftPathEntry.directory(device: 1, inode: 18)

    @Test func collectionCreatedBetweenLoadAndFlushIsRespected() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let key = RatingDraftStorageTestFixtures.key(groupId: group)
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        let absent = try await store.load(key: key)
        #expect(absent == nil)
        try store.stage(draft)
        let collection = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        try FileManager.default.createDirectory(at: collection, withIntermediateDirectories: true)
        try await store.flush()
        let target = GroupScopedStorage.ratingDraftURL(in: collection, key: key)
        let bytes = try Data(contentsOf: target)
        let restored = try JSONDecoder().decode(RatingDraft.self, from: bytes)
        #expect(restored == draft)
    }

    @Test func catalogChecksBothSpellingsOncePerBatchAndLeavesLegacyNamesAlone() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let upper = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let first = RatingDraftStorageTestFixtures.key(groupId: group)
        let second = RatingDraftStorageTestFixtures.key(groupId: group.lowercased())
        let legacy = RatingDraftStorageTestFixtures.key(groupId: "Club-A")
        let local = RatingDraftStorageTestFixtures.key(groupId: nil)
        let named = RatingDraftStorageTestFixtures.key(groupId: "default")
        let files = DraftPathProbe(entries: [upper.path: upperEntry])
        let disk = RatingDraftDiskStorage(rootURL: directory.url, fileAccess: files)
        let results = await disk.load(keys: [first, second, legacy, local, named])
        #expect(results.count == 5)
        for result in results.values {
            let value = try result.get()
            #expect(value == nil)
        }
        #expect(files.probes.value == 2)
        #expect(files.reads.value == 5)
        #expect(files.mutations.value == 0)
        var resolver = RatingDraftPathResolver(root: directory.url, files: files)
        let legacyURL = try resolver.url(for: legacy)
        let localURL = try resolver.url(for: local)
        let namedURL = try resolver.url(for: named)
        #expect(legacyURL.path.contains("/groups/Club-A/"))
        #expect(localURL.path.contains("/groups/default/rating_drafts/local/"))
        #expect(namedURL.path.contains("/groups/default/rating_drafts/group/"))
        #expect(files.probes.value == 2)
    }

    @Test func separateFoldersPreserveTheOnlyExistingFileForEachMember() throws {
        let directory = try TemporaryDirectory()
        let lower = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group.lowercased())
        let upper = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let first = RatingDraftStorageTestFixtures.key(groupId: group)
        let second = RatingDraftStorageTestFixtures.key(groupId: group, movieId: first.movieId)
        let canonicalFile = GroupScopedStorage.ratingDraftURL(in: lower, key: first)
        let collectionFile = GroupScopedStorage.ratingDraftURL(in: upper, key: second)
        let files = DraftPathProbe(entries: [
            lower.path: lowerEntry, upper.path: upperEntry,
            canonicalFile.path: .file, collectionFile.path: .file
        ])
        var resolver = RatingDraftPathResolver(root: directory.url, files: files)
        let firstURL = try resolver.url(for: first)
        let secondURL = try resolver.url(for: second)
        #expect(firstURL == canonicalFile)
        #expect(secondURL == collectionFile)
        #expect(files.probes.value == 6)
    }

    @Test func twoSpellingsOfOneDirectoryAreNotTwoCopies() throws {
        let directory = try TemporaryDirectory()
        let lower = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group.lowercased())
        let upper = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let files = DraftPathProbe(entries: [lower.path: upperEntry, upper.path: upperEntry])
        var resolver = RatingDraftPathResolver(root: directory.url, files: files)
        let key = RatingDraftStorageTestFixtures.key(groupId: group)
        let target = try resolver.url(for: key)
        #expect(target == GroupScopedStorage.ratingDraftURL(in: upper, key: key))
        #expect(files.probes.value == 2)

        let hidden = RatingDraftPathEntry.directory(device: 1, inode: 18, visible: false)
        let oldFiles = DraftPathProbe(entries: [lower.path: upperEntry, upper.path: hidden])
        var oldResolver = RatingDraftPathResolver(root: directory.url, files: oldFiles)
        let oldTarget = try oldResolver.url(for: key)
        #expect(oldTarget == GroupScopedStorage.ratingDraftURL(in: lower, key: key))
    }

    @Test func missingDirectoryIdentifiersDoNotProveTwoPathsAreAliases() throws {
        let directory = try TemporaryDirectory()
        let lower = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group.lowercased())
        let upper = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let key = RatingDraftStorageTestFixtures.key(groupId: group)
        let unknown = RatingDraftPathEntry.directory(device: nil, inode: nil)
        let files = DraftPathProbe(entries: [
            lower.path: unknown, upper.path: unknown,
            GroupScopedStorage.ratingDraftURL(in: lower, key: key).path: .file,
            GroupScopedStorage.ratingDraftURL(in: upper, key: key).path: .file
        ])
        var resolver = RatingDraftPathResolver(root: directory.url, files: files)
        do {
            _ = try resolver.url(for: key)
            Issue.record("Fehlende Kennungen dürfen keine Datei verdecken.")
        } catch RatingDraftPersistenceError.conflictingLocations {}
        #expect(files.probes.value == 4)
    }

    @Test func conflictingCopiesBlockReadingWritingAndRemoval() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let lower = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group.lowercased())
        let upper = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        let key = RatingDraftStorageTestFixtures.key(groupId: group)
        let files = DraftPathProbe(entries: [
            lower.path: lowerEntry, upper.path: upperEntry,
            GroupScopedStorage.ratingDraftURL(in: lower, key: key).path: .file,
            GroupScopedStorage.ratingDraftURL(in: upper, key: key).path: .file
        ])
        let disk = RatingDraftDiskStorage(rootURL: directory.url, fileAccess: files)
        do {
            _ = try await disk.load(key: key)
            Issue.record("Zwei getrennte Entwürfe wurden als eindeutiger Bestand gelesen.")
        } catch RatingDraftPersistenceError.conflictingLocations {}
        do {
            try await disk.write(RatingDraftStorageTestFixtures.draft(key: key), generation: 1)
            Issue.record("Ein Schreibvorgang darf keinen der beiden Entwürfe ersetzen.")
        } catch RatingDraftPersistenceError.conflictingLocations {}
        do {
            try await disk.remove(key: key, generation: 2)
            Issue.record("Ein Löschvorgang darf keinen der beiden Entwürfe entfernen.")
        } catch RatingDraftPersistenceError.conflictingLocations {}
        #expect(files.reads.value == 0)
        #expect(files.mutations.value == 0)
    }
}

/// Models both volume types independently of the simulator's underlying disk.
private nonisolated struct DraftPathProbe: RatingDraftFileAccess {
    let entries: [String: RatingDraftPathEntry]
    let probes = TestEventCounter()
    let reads = TestEventCounter()
    let mutations = TestEventCounter()

    func draftEntry(at url: URL) throws -> RatingDraftPathEntry {
        probes.increment()
        return entries[url.path] ?? .missing
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        reads.increment()
        return nil
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws { mutations.increment() }
    func removeFileIfPresent(at url: URL) throws { mutations.increment() }
}
