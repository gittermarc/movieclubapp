import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftFailureTests {
    @Test func writeFailureRetainsPendingEditAndLastDurableSnapshotForRetry() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await store.load(key: key)
        let old = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(old)
        try await store.flush()
        var new = old
        new.revision = UUID()
        new.content.comment = "Weitergeschrieben\n\nUngekürzt"
        try store.stage(new)
        disk.failWrites = true

        var failed = false
        do { try await store.flush(key: key) }
        catch { failed = error is RatingDraftTestFileAccess.Failure }
        #expect(failed)
        #expect(store.latestDraft(key: key) == new)
        #expect(store.errorMessage(key: key) != nil)
        let duringFailure = RatingDraftStore(rootURL: directory.url)
        let retained = try await duringFailure.load(key: key)
        #expect(retained == old)

        disk.failWrites = false
        try await store.flush(key: key)
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == new)
        #expect(store.errorMessage(key: key) == nil)
    }

    @Test func failedRemovalOfUnwrittenDraftDoesNotSuppressItsNextCheckpoint() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await store.load(key: key)
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(draft)
        disk.failRemoves = true

        var failed = false
        do { _ = try await store.remove(key: key, matchingRevision: draft.revision) }
        catch { failed = error is RatingDraftTestFileAccess.Failure }
        #expect(failed)
        #expect(store.latestDraft(key: key) == draft)
        disk.failRemoves = false
        try await store.flush(key: key)

        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == draft)
        #expect(disk.writes == 1)
    }

    @Test func corruptAndFutureVersionFilesCannotBeOverwrittenOrRemoved() async throws {
        let directory = try TemporaryDirectory()
        for futureVersion in [false, true] {
            let key = RatingDraftStorageTestFixtures.key()
            let draft = RatingDraftStorageTestFixtures.draft(key: key)
            let data: Data
            if futureVersion {
                let encoded = try JSONEncoder().encode(draft)
                var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
                object["schemaVersion"] = 91
                data = try JSONSerialization.data(withJSONObject: object)
            } else {
                data = Data("{damaged-draft".utf8)
            }
            let url = GroupScopedStorage.ratingDraftURL(root: directory.url, key: key)
            try AtomicRatingDraftFileAccess().writeDataAtomically(data, to: url)
            let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
            var failed = false
            do { _ = try await store.load(key: key) }
            catch { failed = true }
            #expect(failed)
            #expect(throws: RatingDraftPersistenceError.notLoaded) { try store.stage(draft) }
            var removalFailed = false
            do { _ = try await store.remove(key: key, matchingRevision: draft.revision) }
            catch { removalFailed = true }
            #expect(removalFailed)
            try await store.flush()
            let retained = try Data(contentsOf: url)
            #expect(retained == data)
        }
    }

    @Test func corruptionAfterSuccessfulReadAlsoBlocksWriteAndRemoval() async throws {
        let directory = try TemporaryDirectory()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        _ = try await store.load(key: key)
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(draft)
        let damaged = Data("changed outside this editor".utf8)
        let url = GroupScopedStorage.ratingDraftURL(root: directory.url, key: key)
        try AtomicRatingDraftFileAccess().writeDataAtomically(damaged, to: url)
        var writeFailed = false
        do { try await store.flush() }
        catch { writeFailed = true }
        var removalFailed = false
        do { _ = try await store.remove(key: key, matchingRevision: draft.revision) }
        catch { removalFailed = true }
        #expect(writeFailed)
        #expect(removalFailed)
        #expect(store.latestDraft(key: key) == draft)
        let retained = try Data(contentsOf: url)
        #expect(retained == damaged)
    }
}
