import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingDraftStatusProjectionTests {
    @Test func readingPersistedStatusRestoresBaselineWithoutEditingOrWriting() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let draft = RatingDraftStorageTestFixtures.draft(key: RatingDraftStorageTestFixtures.key())
        let writer = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await writer.load(key: draft.key)
        try writer.stage(draft)
        try await writer.flush()
        let file = GroupScopedStorage.ratingDraftURL(root: directory.url, key: draft.key)
        let originalData = try Data(contentsOf: file)
        let reader = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        let projection = MovieRatingDraftStatusProjection(store: reader)
        let context = makeContext(for: draft.key)

        await projection.refresh(context: context)
        try await reader.flush()

        #expect(projection.context == context)
        #expect(projection.hasDraft)
        #expect(projection.baselineRatingID == draft.baseline?.id)
        #expect(projection.errorMessage == nil)
        #expect(reader.latestDraft(key: draft.key) == draft)
        #expect(disk.writes == 1)
        let currentData = try Data(contentsOf: file)
        #expect(currentData == originalData)
    }

    @Test func readingAbsentStatusDoesNotCreateAnEditorDraftOrDirectory() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        let key = RatingDraftStorageTestFixtures.key()
        let projection = MovieRatingDraftStatusProjection(store: store)

        await projection.refresh(context: makeContext(for: key))
        try await store.flush()

        #expect(!projection.hasDraft)
        #expect(projection.baselineRatingID == nil)
        #expect(projection.errorMessage == nil)
        #expect(store.latestDraft(key: key) == nil)
        #expect(disk.writes == 0)
        let directoryPath = GroupScopedStorage.ratingDraftURL(root: directory.url, key: key)
            .deletingLastPathComponent().path
        #expect(!FileManager.default.fileExists(atPath: directoryPath))
    }

    @Test func switchingContextClearsThePreviousDraftAndBaselineStatus() async throws {
        let directory = try TemporaryDirectory()
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        let previous = RatingDraftStorageTestFixtures.draft(key: RatingDraftStorageTestFixtures.key())
        _ = try await store.load(key: previous.key)
        try store.stage(previous)
        try await store.flush()
        let projection = MovieRatingDraftStatusProjection(store: store)
        await projection.refresh(context: makeContext(for: previous.key))
        #expect(projection.hasDraft)
        #expect(projection.baselineRatingID == previous.baseline?.id)
        let nextKey = RatingDraftKey(
            groupId: "group-b", movieId: previous.key.movieId, reviewerId: previous.key.reviewerId
        )
        let nextContext = makeContext(for: nextKey)

        await projection.refresh(context: nextContext)

        #expect(projection.context == nextContext)
        #expect(!projection.hasDraft)
        #expect(projection.baselineRatingID == nil)
        #expect(projection.errorMessage == nil)
        #expect(store.latestDraft(key: previous.key) == previous)
        await projection.refresh(context: nil)
        #expect(projection.context == nil)
        #expect(!projection.hasDraft)
        #expect(projection.baselineRatingID == nil)
    }

    @Test func refreshAfterSharedStoreRemovalClearsDetailStatus() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let sharedStore = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        let draft = RatingDraftStorageTestFixtures.draft(key: RatingDraftStorageTestFixtures.key())
        _ = try await sharedStore.load(key: draft.key)
        try sharedStore.stage(draft)
        try await sharedStore.flush()
        let projection = MovieRatingDraftStatusProjection(store: sharedStore)
        let context = makeContext(for: draft.key)
        await projection.refresh(context: context)
        #expect(projection.hasDraft)

        let removed = try await sharedStore.remove(key: draft.key, matchingRevision: draft.revision)
        await projection.refresh(context: context)

        #expect(removed)
        #expect(projection.context == context)
        #expect(!projection.hasDraft)
        #expect(projection.baselineRatingID == nil)
        #expect(projection.errorMessage == nil)
        #expect(disk.writes == 1)
        let path = GroupScopedStorage.ratingDraftURL(root: directory.url, key: draft.key).path
        #expect(!FileManager.default.fileExists(atPath: path))
    }

    private func makeContext(for key: RatingDraftKey) -> RatingDraftEditorContext {
        RatingDraftEditorContext(
            key: key,
            writeContext: MovieRatingWriteContext(groupId: key.groupId, activationID: UUID()),
            reviewerName: "Marc"
        )
    }
}
