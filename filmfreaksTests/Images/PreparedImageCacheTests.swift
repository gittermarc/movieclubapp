import Foundation
import Testing
@testable import filmfreaks

nonisolated struct PreparedImageCacheTests {
    @Test func concurrentConsumersAndLaterHitsReuseDownloadAndPreparedBitmap() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = ImageArtworkTestSource(held: true)
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) }, preparer: preparer)
        let url = ImageArtworkTestSupport.url
        let target = ImageArtworkTestSupport.target
        let first = Task { try await store.preparedImage(for: url, target: target) }
        await source.waitForRequests(1, url: url)
        let second = Task { try await store.preparedImage(for: url, target: target) }
        first.cancel()
        await source.release()
        let bitmap = try await second.value
        _ = try? await first.value
        let cached = try await store.preparedImage(for: url, target: target)
        #expect(bitmap.image === cached.image)
        #expect(await source.count(url) == 1)
        #expect(await preparer.count == 1)
        #expect(await preparer.preparedOnMainThread == false)
    }

    @Test func distinctVariantsShareEncodedDataAndClearAlsoInvalidatesDiskData() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = ImageArtworkTestSource()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) }, preparer: preparer)
        let url = ImageArtworkTestSupport.url
        _ = try await store.preparedImage(for: url, target: ImageArtworkTestSupport.target)
        let different = try #require(ImagePixelSize(pixelsWide: 32, pixelsHigh: 64))
        _ = try await store.preparedImage(for: url, target: different)
        #expect(await source.count(url) == 1)
        #expect(await preparer.count == 2)
        await store.removeAll()
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        _ = try await store.preparedImage(for: url, target: different)
        #expect(await source.count(url) == 2)
        #expect(await preparer.count == 3)
    }

    @Test func lateRawDataCannotRepopulateAClearedCache() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = ImageArtworkTestSource(held: true)
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) })
        let url = ImageArtworkTestSupport.url
        let task = Task { try await store.preparedImage(for: url, target: ImageArtworkTestSupport.target) }
        await source.waitForRequests(1, url: url)
        await store.removeAll()
        await source.release()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        _ = try await store.preparedImage(for: url, target: ImageArtworkTestSupport.target)
        #expect(await source.count(url) == 2)
    }

    @Test func latePreparedResultCannotRepopulateAClearedCache() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let bitmap = try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
        let source = ImageArtworkTestSource()
        let preparer = ImageArtworkTestPreparer(held: true, suppliedBitmap: bitmap)
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) }, preparer: preparer)
        let url = ImageArtworkTestSupport.url
        let task = Task { try await store.preparedImage(for: url, target: ImageArtworkTestSupport.target) }
        await preparer.waitUntilStarted()
        await store.removeAll()
        await preparer.release()
        await #expect(throws: CancellationError.self) { try await task.value }
        _ = try await store.preparedImage(for: url, target: ImageArtworkTestSupport.target)
        #expect(await source.count(url) == 2)
        #expect(await preparer.count == 2)
    }

    @Test func decodedBudgetEvictsLeastRecentlyUsedAndSkipsOversizedImages() async throws {
        let bitmap = try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
        let keys = (1...3).map { PreparedImageKey(
            url: ImageArtworkTestSupport.url.appendingPathComponent(String($0)), target: ImageArtworkTestSupport.target) }
        var cache = PreparedImageMemoryCache(maximumBytes: bitmap.byteCost * 2)
        cache.insert(bitmap, for: keys[0])
        cache.insert(bitmap, for: keys[1])
        _ = cache.value(for: keys[0])
        cache.insert(bitmap, for: keys[2])
        #expect(cache.value(for: keys[1]) == nil)
        #expect(cache.value(for: keys[0]) != nil)
        #expect(cache.totalBytes <= cache.maximumBytes)
        var tiny = PreparedImageMemoryCache(maximumBytes: bitmap.byteCost - 1)
        tiny.insert(bitmap, for: keys[0])
        #expect(tiny.totalBytes == 0)
        cache.removeAll()
        #expect(cache.totalBytes == 0)
    }

    @Test func defaultLiveSourceRemainsBlockedEvenWithAnInjectedCacheDirectory() async {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(DataSafetyRuntime.requiresIsolation)
        let store = ImageCacheStore(directory: directory)
        await #expect(throws: DataSafetyIsolationError.self) {
            try await store.preparedImage(for: ImageArtworkTestSupport.url, target: ImageArtworkTestSupport.target)
        }
    }
}
