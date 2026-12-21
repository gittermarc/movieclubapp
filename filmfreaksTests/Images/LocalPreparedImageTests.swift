import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

nonisolated struct LocalPreparedImageTests {
    private let url = ImageArtworkTestSupport.url
    private let target = ImageArtworkTestSupport.target

    @Test func coldMissNeverCreatesADirectoryOrTriesTheSource() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = ImageArtworkTestSource()
        let access = ImageDiskTestAccess()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) },
                                    preparer: preparer, diskAccess: access)
        let miss = try await store.localPreparedImage(for: [url, url], target: target)
        #expect(miss == nil)
        #expect(await source.count(url) == 0)
        #expect(await preparer.count == 0)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
        let io = access.snapshot()
        #expect(io.probeCalls == 1)
        #expect(io.inventoryCalls == 0)
        #expect(io.writeCalls == 0)
        #expect(io.deleteCalls == 0)
    }

    @Test func preparedHitRequiresExactPixelsAndOtherSizesUseTheEncodedRAMEntry() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = ImageDiskTestSupport.file(for: url, in: directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try ImageArtworkTestSupport.png.write(to: file)
        let source = ImageArtworkTestSource()
        let access = ImageDiskTestAccess()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) },
                                    preparer: preparer, diskAccess: access)
        // Warm both existing RAM tiers through the normal, disk-backed path.
        let warm = try await store.preparedImage(for: url, target: target)
        try FileManager.default.removeItem(at: file)
        let exact = try await store.localPreparedImage(for: [url], target: target)
        let hit = try #require(exact)
        #expect(hit.image === warm.image)
        #expect(await preparer.count == 1)

        let small = try #require(ImagePixelSize(pixelsWide: 32, pixelsHigh: 64))
        let other = try await store.localPreparedImage(for: [url], target: small)
        let resized = try #require(other)
        #expect(resized.image.width <= small.width)
        #expect(resized.image.height <= small.height)
        #expect(resized.image.width < warm.image.width)
        #expect(await preparer.count == 2)
        #expect(await preparer.preparedOnMainThread == false)
        #expect(await source.count(url) == 0)
        #expect(access.snapshot().probeCalls == 0)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test(arguments: [false, true])
    func corruptImageIsPreservedAndOnlyExplicitAlternativesAreTried(allowFallback: Bool) async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fallback = url.appendingPathComponent("smaller")
        let corrupt = ImageDiskTestSupport.file(for: url, in: directory)
        let usable = ImageDiskTestSupport.file(for: fallback, in: directory)
        try ImageDiskTestSupport.seed(corrupt, bytes: 11)
        try ImageArtworkTestSupport.png.write(to: usable)
        let old = ImageDiskTestSupport.old
        try FileManager.default.setAttributes([.modificationDate: old], ofItemAtPath: usable.path)
        let source = ImageArtworkTestSource()
        let access = ImageDiskTestAccess()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(maxDiskBytes: ImageArtworkTestSupport.png.count, directory: directory,
            source: .local { await source.load($0) }, preparer: preparer, diskAccess: access)
        let candidates = allowFallback ? [url, url, fallback] : [url]
        let image = try await store.localPreparedImage(for: candidates, target: target)
        #expect((image != nil) == allowFallback)
        let expected = allowFallback ? 2 : 1
        #expect(await preparer.count == expected)
        #expect(await source.count(url) == 0)
        #expect(await source.count(fallback) == 0)
        let io = access.snapshot()
        #expect(io.probeCalls == expected)
        #expect(io.inventoryCalls == 0)
        #expect(io.writeCalls == 0)
        #expect(io.deleteCalls == 0)
        #expect(await store.knownDiskBytes == 0)
        #expect(try Data(contentsOf: corrupt) == Data(repeating: 9, count: 11))
        #expect(try Data(contentsOf: usable) == ImageArtworkTestSupport.png)
        let attributes = try FileManager.default.attributesOfItem(atPath: usable.path)
        #expect(attributes[.modificationDate] as? Date == old)
    }

    @Test func accessGateRunsBeforeAnyDiskProbeEvenWithASeededFile() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try ImageArtworkTestSupport.png.write(to: ImageDiskTestSupport.file(for: url, in: directory))
        let access = ImageDiskTestAccess()
        let restricted = ImageDataSource(requiresLiveServices: true) { _ in
            Issue.record("A probe must never invoke the transport")
            return Data()
        }
        let store = ImageCacheStore(directory: directory, source: restricted,
                                    preparer: ImagePreparationWorker(), diskAccess: access)
        await #expect(throws: DataSafetyIsolationError.self) {
            try await store.localPreparedImage(for: [url], target: target)
        }
        #expect(access.snapshot().probeCalls == 0)
    }
}
