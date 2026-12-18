import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SettingsCacheClearFilesystemTests {
    @Test func realCacheClearPreservesUserFilesAndMeasuresLegitimateNewDownload() async throws {
        let manager = FileManager.default
        let root = manager.temporaryDirectory
            .appendingPathComponent("settings-cache-clear-\(UUID().uuidString)", isDirectory: true)
        defer { try? manager.removeItem(at: root) }
        let imageDirectory = root.appendingPathComponent("ImageCacheStore", isDirectory: true)
        let metadataDirectory = root.appendingPathComponent("TMDbMetadata", isDirectory: true)
        try manager.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
        try manager.createDirectory(at: metadataDirectory, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 12).write(to: imageDirectory.appendingPathComponent("old.img"))
        try Data(repeating: 2, count: 8).write(to: metadataDirectory.appendingPathComponent("old.json"))

        let support = root.appendingPathComponent("UserData", isDirectory: true)
        let avatarStorage = MemberAvatarStorage(rootURL: support)
        let member = UUID()
        let originalBytes = Data([6, 2, 6, 4, 3, 3, 8])
        try avatarStorage.storeAvatar(originalBytes, memberId: member, groupId: "cache-test-group")
        let avatarURL = avatarStorage.avatarURL(memberId: member, groupId: "cache-test-group")
        let scope = MovieFeedbackScope(groupID: "cache-test-group", memberID: member)
        let entry = MovieFeedbackEntry(movieID: 951001, changeID: UUID(), title: "Blaue Stunde", year: 2020)
        let disk = MovieFeedbackDisk(root: support)
        let saved = try await disk.perform(.hide(entry), scope: scope, lease: MovieFeedbackLease())
        try #require(saved.entries == [entry])
        let feedbackURL = disk.archive.url(for: scope)
        let feedbackBytes = try Data(contentsOf: feedbackURL)
        var protectedURLs = [avatarURL]
        for path in ["Movies/movies.json", "Ratings/ratings.json", "Drafts/draft.json", "Journals/journal.json"] {
            let url = support.appendingPathComponent(path)
            try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try originalBytes.write(to: url)
            protectedURLs.append(url)
        }

        // Every dependency is private to this fixture; neither network nor live singleton is used.
        let preparer = ImagePreparationWorker()
        let images = ImageCacheStore(directory: imageDirectory,
            source: .local { _ in Data(repeating: 7, count: 23) }, preparer: preparer)
        let avatars = MemberAvatarImageCache(preparer: preparer, read: { _ in originalBytes })
        let metadata = TMDbMetadataCacheFileStore(baseDirectory: root)
        let responses = URLCache(memoryCapacity: 1024, diskCapacity: 0, diskPath: nil)
        let worker = SettingsCacheSizeWorker(cachesDirectory: root)
        let posterURL = try #require(URL(string: "https://cache-fixture.invalid/new-poster"))
        let service = SettingsCacheService(read: { await worker.measure() }, clear: {
            await images.removeAll()
            await avatars.removeAll()
            await metadata.removeAll()
            responses.removeAllCachedResponses()
            // A legitimate local-source download can refill the cache before the next inventory.
            do { _ = try await images.data(for: posterURL) }
            catch { Issue.record("The injected offline download failed: \(error)") }
        })
        let completed = AsyncStream<Void>.makeStream()
        let observation = service.observe { didClear in
            if didClear { completed.continuation.yield(Void()) }
        }
        defer {
            service.stopObserving(observation)
            completed.continuation.finish()
        }
        let model = SettingsCacheViewModel(service: service)
        await model.appear()?.value
        #expect(model.measurement == .complete(bytes: 20))
        #expect(model.clear())
        var iterator = completed.stream.makeAsyncIterator()
        _ = await iterator.next()
        await model.refresh()?.value

        #expect(model.measurement == .complete(bytes: 23))
        #expect(!model.isLoading)
        #expect(!model.isClearing)
        #expect(try manager.contentsOfDirectory(atPath: metadataDirectory.path).isEmpty)
        for url in protectedURLs { #expect(try Data(contentsOf: url) == originalBytes) }
        #expect(avatarStorage.avatarData(memberId: member, groupId: "cache-test-group") == originalBytes)
        #expect(try Data(contentsOf: feedbackURL) == feedbackBytes)
        let reopened = MovieFeedbackDisk(root: support)
        let snapshot = try await reopened.perform(.load, scope: scope, lease: MovieFeedbackLease())
        #expect(snapshot == saved)
        model.disappear()
    }
}
