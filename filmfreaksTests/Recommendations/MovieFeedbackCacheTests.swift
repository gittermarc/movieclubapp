import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackCacheTests {
    @Test func clearingRealImageAndMetadataDirectoriesPreservesConfirmedFeedbackBytes() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let result = await store.hide(movieID: 73, context: context)
        let entry = try #require(result)
        let root = rig.resources.rootURL
        let url = MovieFeedbackArchive(root: root).url(for: context.scope)
        let before = try Data(contentsOf: url)
        let images = root.appendingPathComponent("ImageCacheStore", isDirectory: true)
        let metadata = root.appendingPathComponent("TMDbMetadata", isDirectory: true)
        let manager = FileManager.default
        for directory in [images, metadata] {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data([1, 2, 3]).write(to: directory.appendingPathComponent("cached.dat"))
        }

        let worker = SettingsCacheSizeWorker(cachesDirectory: root)
        let preparer = ImagePreparationWorker()
        let posters = ImageCacheStore(directory: images, source: .local { _ in Data() }, preparer: preparer,
                                      now: { Date(timeIntervalSince1970: 1_700_000_000) })
        let avatars = MemberAvatarImageCache(preparer: preparer, read: { _ in Data() })
        let responses = URLCache(memoryCapacity: 1024, diskCapacity: 0, diskPath: nil)
        let tmdb = TMDbMetadataCacheFileStore(baseDirectory: root)
        let cache = SettingsCacheService(read: { await worker.measure() }, clear: {
            await posters.removeAll()
            await avatars.removeAll()
            await tmdb.removeAll()
            responses.removeAllCachedResponses()
        })
        let initial = await cache.measure()
        #expect(initial == .complete(bytes: 6))
        let admitted = cache.startClear()
        try #require(admitted)
        try await dataSafetyEventually("Cache clear must complete in the isolated root") { !cache.isClearing }
        let empty = await cache.measure()
        #expect(empty == .complete(bytes: 0))
        let after = try Data(contentsOf: url)
        #expect(after == before)
        let restarted = rig.makeStore()
        _ = try await rig.loadedContext(restarted)
        #expect(restarted.entries == [entry])
    }
}
