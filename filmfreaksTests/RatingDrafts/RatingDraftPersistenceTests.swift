import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftPersistenceTests {
    @Test func closingFlushAndRestartRestoreRawTextAllCriteriaAndBaseline() async throws {
        let directory = try TemporaryDirectory()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        let absent = try await store.load(key: key)
        #expect(absent == nil)
        var draft = RatingDraftStorageTestFixtures.draft(key: key, comment: "  Anfang\n\nAbsatz mit laufendem Text  \n")
        draft.content.scores = Dictionary(uniqueKeysWithValues: RatingCriterion.allCases.enumerated().map { ($0.element, $0.offset % 4) })
        try store.stage(draft)
        try await store.flush(key: key)

        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: key)
        #expect(restored == draft)
        #expect(restored?.content.comment == "  Anfang\n\nAbsatz mit laufendem Text  \n")
        #expect(restored?.content.scores.count == 7)
        #expect(restored?.baseline == draft.baseline)
    }

    @Test func moviesGroupsReviewersAndNamedDefaultHaveDistinctFiles() async throws {
        let directory = try TemporaryDirectory()
        let movieId = UUID()
        let reviewerId = UUID()
        let keys = [
            RatingDraftStorageTestFixtures.key(groupId: nil, movieId: movieId, reviewerId: reviewerId),
            RatingDraftStorageTestFixtures.key(groupId: "default", movieId: movieId, reviewerId: reviewerId),
            RatingDraftStorageTestFixtures.key(groupId: "group-a", movieId: movieId, reviewerId: reviewerId),
            RatingDraftStorageTestFixtures.key(groupId: "group-b", movieId: movieId, reviewerId: reviewerId),
            RatingDraftStorageTestFixtures.key(groupId: "group-a", reviewerId: reviewerId),
            RatingDraftStorageTestFixtures.key(groupId: "group-a", movieId: movieId)
        ]
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        for (index, key) in keys.enumerated() {
            _ = try await store.load(key: key)
            try store.stage(RatingDraftStorageTestFixtures.draft(key: key, comment: "Fassung \(index)"))
        }
        try await store.flush()
        let restarted = RatingDraftStore(rootURL: directory.url)
        for (index, key) in keys.enumerated() {
            let restored = try await restarted.load(key: key)
            #expect(restored?.content.comment == "Fassung \(index)")
        }
        let paths = Set(keys.map { GroupScopedStorage.ratingDraftURL(root: directory.url, key: $0) })
        #expect(paths.count == keys.count)
    }

    @Test func groupCanonicalizationAndMemberRenameRetainIdentity() async throws {
        let directory = try TemporaryDirectory()
        let groupId = UUID()
        let key = RatingDraftStorageTestFixtures.key(groupId: " \(groupId.uuidString)\n")
        let canonical = RatingDraftKey(groupId: groupId.uuidString.lowercased(), movieId: key.movieId, reviewerId: key.reviewerId)
        let whitespace = RatingDraftKey(groupId: " \n ", movieId: key.movieId, reviewerId: key.reviewerId)
        #expect(key == canonical)
        #expect(whitespace.groupId == nil)
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        _ = try await store.load(key: key)
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(draft)
        try await store.flush()

        var renamed = draft.baseline
        renamed?.reviewerName = "Neuer Name"
        let restarted = RatingDraftStore(rootURL: directory.url)
        let restored = try await restarted.load(key: canonical)
        #expect(restored == draft)
        #expect(RatingDraftBaseline.matches(restored?.baseline, renamed))
    }

    @Test func openingAbsentOrExistingDraftDoesNotWrite() async throws {
        let directory = try TemporaryDirectory()
        let disk = RatingDraftTestFileAccess()
        let key = RatingDraftStorageTestFixtures.key()
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: disk, debounce: 600)
        _ = try await store.load(key: key)
        try await store.flush()
        #expect(disk.writes == 0)
        #expect(!FileManager.default.fileExists(atPath: GroupScopedStorage.ratingDraftURL(root: directory.url, key: key).deletingLastPathComponent().path))
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        try store.stage(draft)
        try await store.flush()
        let restarted = RatingDraftStore(rootURL: directory.url, fileAccess: disk)
        _ = try await restarted.load(key: key)
        try await restarted.flush()
        #expect(disk.writes == 1)
        #expect(!disk.performedOperationOnMainThread)
    }

    @Test func matchingRemovalIsDurableAcrossRestartAndDoesNotAffectOtherDrafts() async throws {
        let directory = try TemporaryDirectory()
        let key = RatingDraftStorageTestFixtures.key()
        let otherKey = RatingDraftStorageTestFixtures.key()
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        let other = RatingDraftStorageTestFixtures.draft(key: otherKey)
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        for draft in [draft, other] {
            _ = try await store.load(key: draft.key)
            try store.stage(draft)
        }
        try await store.flush()
        let removed = try await store.remove(key: key, matchingRevision: draft.revision)
        #expect(removed)
        let restarted = RatingDraftStore(rootURL: directory.url)
        let absent = try await restarted.load(key: key)
        let retained = try await restarted.load(key: otherKey)
        #expect(absent == nil)
        #expect(retained == other)
    }
}
