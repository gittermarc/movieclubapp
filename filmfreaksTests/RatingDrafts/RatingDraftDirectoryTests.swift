import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftDirectoryTests {
    @Test func fileInPlaceOfGroupsSurvivesFailedCheckpointAndRetryKeepsDraft() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let files = FileManager.default
        let key = RatingDraftStorageTestFixtures.key(groupId: "87F741F2-01DA-4652-86D9-77B887144511")
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        _ = try await store.load(key: key)
        try store.stage(draft)

        // Simulate a collision after a valid load. Only the test can remove it.
        let marker = Data("belegt".utf8)
        let blocker = try directory.createFile(named: GroupScopedStorage.groupsFolderName, contents: marker)
        do {
            try await store.flush(key: key)
            Issue.record("Eine Datei darf nicht als Gruppenverzeichnis akzeptiert werden.")
        } catch {
            #expect(store.errorMessage(key: key) != nil)
        }
        let unchanged = try Data(contentsOf: blocker)
        #expect(unchanged == marker)
        #expect(store.latestDraft(key: key) == draft)
        try files.removeItem(at: blocker)
        try await store.flush(key: key)
        #expect(store.errorMessage(key: key) == nil)
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == draft)
    }

    @Test func writesReuseExistingDraftDirectoryAndPreserveSiblingBytes() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let root = directory.url.appendingPathComponent("isolated", isDirectory: true)
        let group = "87F741F2-01DA-4652-86D9-77B887144511"
        let first = RatingDraftStorageTestFixtures.key(groupId: group)
        let second = RatingDraftStorageTestFixtures.key(groupId: group.lowercased(), movieId: first.movieId)
        let file = GroupScopedStorage.ratingDraftURL(root: root, key: first)
        let sibling = GroupScopedStorage.ratingDraftURL(root: root, key: second)
        #expect(file.deletingLastPathComponent() == sibling.deletingLastPathComponent())
        #expect(file != sibling)

        let writer = RatingDraftStore(rootURL: root, debounce: 600)
        _ = try await writer.load(key: first)
        #expect(!FileManager.default.fileExists(atPath: root.path))
        let initial = RatingDraftStorageTestFixtures.draft(key: first, comment: "Erste Fassung")
        try writer.stage(initial)
        try await writer.flush()
        let bytes = try Data(contentsOf: file)

        let other = RatingDraftStorageTestFixtures.draft(key: second, comment: "Zweite Person")
        let otherWriter = RatingDraftStore(rootURL: root, debounce: 600)
        _ = try await otherWriter.load(key: second)
        try otherWriter.stage(other)
        try await otherWriter.flush()
        let preserved = try Data(contentsOf: file)
        #expect(preserved == bytes)

        let reader = RatingDraftStore(rootURL: root)
        let firstRead = try await reader.load(key: first)
        let secondRead = try await reader.load(key: second)
        #expect(firstRead == initial)
        #expect(secondRead == other)
    }
}
