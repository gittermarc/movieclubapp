import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftPersistenceTests {
    @Test func refreshGroupDirectoryAndCanonicalDraftSurviveSeparateStoreReads() async throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let group = "87F741F2-01DA-4652-86D9-77B887144511"
        let original = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: group)
        // Build the pre-existing collection independently of the draft writer.
        let files = FileManager.default
        let groups = original.deletingLastPathComponent()
        try files.createDirectory(at: groups, withIntermediateDirectories: false)
        try files.createDirectory(at: original, withIntermediateDirectories: false)
        #expect(original.lastPathComponent == group)
        let collection = original.appendingPathComponent("movies_watched.json")
        let marker = Data("[]".utf8)
        try marker.write(to: collection, options: .atomic)

        let key = RatingDraftStorageTestFixtures.key(groupId: group)
        #expect(key.groupId == group.lowercased())
        let canonical = GroupScopedStorage.groupDirectoryURL(root: directory.url, groupId: key.groupId)
        var isDirectory: ObjCBool = false
        let alreadyVisible = files.fileExists(atPath: canonical.path, isDirectory: &isDirectory)
        print("TMC-PR02-FIX07 Entwurf Sammlung bereit, kanonischer Ordner sichtbar=\(alreadyVisible && isDirectory.boolValue)")
        let draft = RatingDraft(key: key, content: RatingDraftContent(comment: "Lokaler Text"),
                                updatedAt: RatingDraftStorageTestFixtures.date, baseline: nil)
        let store = RatingDraftStore(rootURL: directory.url, debounce: 600)
        // Verify the exact physical path independently of the production
        // resolver. The JSON key still uses the canonical lowercase UUID.
        let draftFile = original.appendingPathComponent("rating_drafts", isDirectory: true)
            .appendingPathComponent("group", isDirectory: true)
            .appendingPathComponent(key.movieId.uuidString.lowercased(), isDirectory: true)
            .appendingPathComponent(key.reviewerId.uuidString.lowercased() + ".json")
        let absent = try await store.load(key: key)
        #expect(absent == nil)
        #expect(!files.fileExists(atPath: draftFile.deletingLastPathComponent().path))
        #expect(!files.fileExists(atPath: GroupScopedStorage.ratingDraftURL(root: directory.url, key: key).path))
        try store.stage(draft)
        print("TMC-PR02-FIX07 Entwurf vor Flush")
        try await store.flush()
        print("TMC-PR02-FIX07 Entwurf nach Flush")
        let persisted = try JSONDecoder().decode(RatingDraft.self, from: Data(contentsOf: draftFile))
        #expect(persisted == draft)
        #expect(persisted.key.groupId == group.lowercased())
        if !alreadyVisible {
            #expect(!files.fileExists(atPath: canonical.path))
        }
        let reader = RatingDraftStore(rootURL: directory.url)
        let reopened = RatingDraftKey(groupId: group.lowercased(), movieId: key.movieId, reviewerId: key.reviewerId)
        let restored = try await reader.load(key: reopened)
        let unchanged = try Data(contentsOf: collection)
        #expect(restored == draft)
        #expect(unchanged == marker)
        let removed = try await reader.remove(key: key, matchingRevision: draft.revision)
        #expect(removed)
        #expect(!files.fileExists(atPath: draftFile.path))
        let fresh = RatingDraftStore(rootURL: directory.url)
        let removedDraft = try await fresh.load(key: reopened)
        #expect(removedDraft == nil)
        let markerAfterRemoval = try Data(contentsOf: collection)
        #expect(markerAfterRemoval == marker)
    }

    #if DEBUG
    @Test func refreshCheckpointRequiresReadbackAndPropagatesWriteFailure() async throws {
        let directory = try TemporaryDirectory()
        let root = directory.url.appendingPathComponent("RefreshDrafts", isDirectory: true)
        let disk = RatingDraftUITestDraftFileAccess()
        let failures = TestEventCounter()
        let verified = TestEventCounter()
        let access = AppShellUITestDraftCheckpoint(base: disk) { code in
            if code == "write/cocoa-\(CocoaError.Code.fileWriteNoPermission.rawValue)" { failures.increment() }
            if code == "verified" { verified.increment() }
        }
        let store = RatingDraftStore(rootURL: root, fileAccess: access, debounce: 600)
        let key = RatingDraftStorageTestFixtures.key(groupId: "87F741F2-01DA-4652-86D9-77B887144511")
        let draft = RatingDraftStorageTestFixtures.draft(key: key, comment: "Unverändert")
        _ = try await store.load(key: key)
        disk.setFailWrites(true)
        try store.stage(draft)
        do {
            try await store.flush()
            Issue.record("Der Testzugriff hat den Schreibfehler verschluckt.")
        } catch let error as CocoaError {
            #expect(error.code == .fileWriteNoPermission)
        }
        #expect(failures.value == 1)
        #expect(verified.value == 0)
        #expect(store.latestDraft(key: key) == draft)
        disk.setFailWrites(false)
        try await store.flush()
        #expect(verified.value == 1)
        let reader = RatingDraftStore(rootURL: root)
        let restored = try await reader.load(key: key)
        #expect(restored == draft)
    }
    @Test func refreshCheckpointRejectsDifferentBytesAfterApparentWriteSuccess() async throws {
        let directory = try TemporaryDirectory()
        let detected = TestEventCounter()
        let verified = TestEventCounter()
        let access = AppShellUITestDraftCheckpoint(base: ChangedDraftBytes()) { code in
            if code.hasPrefix("verify/cocoa-") { detected.increment() }
            if code == "verified" { verified.increment() }
        }
        let store = RatingDraftStore(rootURL: directory.url, fileAccess: access, debounce: 600)
        let key = RatingDraftStorageTestFixtures.key()
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        _ = try await store.load(key: key)
        try store.stage(draft)
        do {
            try await store.flush()
            Issue.record("Abweichende Bytes dürfen keine erfolgreiche Sicherung bestätigen.")
        } catch let error as CocoaError {
            #expect(error.code == .fileReadCorruptFile)
        }
        #expect(detected.value == 1)
        #expect(verified.value == 0)
        #expect(store.latestDraft(key: key) == draft)
    }

    private nonisolated struct ChangedDraftBytes: RatingDraftFileAccess {
        let disk = AtomicRatingDraftFileAccess()

        func readDataIfPresent(at url: URL) throws -> Data? {
            try disk.readDataIfPresent(at: url)
        }

        func writeDataAtomically(_ data: Data, to url: URL) throws {
            var changed = data
            changed.append(0x20)
            try disk.writeDataAtomically(changed, to: url)
        }

        func removeFileIfPresent(at url: URL) throws {
            try disk.removeFileIfPresent(at: url)
        }
    }
    #endif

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
