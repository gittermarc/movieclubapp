import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ImageDiskAdmissionTests {
    @Test(arguments: [0, -10])
    func nonPositiveBudgetSkipsDiskAndKeepsPreparedAndRawSharing(budget: Int) async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let existing = directory.appendingPathComponent("existing.img")
        try ImageDiskTestSupport.seed(existing, bytes: 4)
        let access = ImageDiskTestAccess()
        let source = ImageArtworkTestSource()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(maxDiskBytes: budget, directory: directory,
            source: .local { await source.load($0) }, preparer: preparer, diskAccess: access)
        let first = try await store.preparedImage(for: ImageArtworkTestSupport.url,
                                                target: ImageArtworkTestSupport.target)
        let second = try await store.preparedImage(for: ImageArtworkTestSupport.url,
                                                 target: ImageArtworkTestSupport.target)
        #expect(first.image === second.image)
        #expect(try await store.data(for: ImageArtworkTestSupport.url) == ImageArtworkTestSupport.png)
        #expect(await source.count(ImageArtworkTestSupport.url) == 1)
        #expect(await preparer.count == 1)
        #expect(access.snapshot().inventoryCalls == 0)
        #expect(access.snapshot().writeCalls == 0)
        #expect(access.snapshot().deleteCalls == 0)
        #expect(try Data(contentsOf: existing) == Data(repeating: 9, count: 4))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["existing.img"])
    }

    @Test func oversizedOriginalSkipsDiskWithoutEvictingOthersAndStillPreparesVariants() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let existing = directory.appendingPathComponent("existing.img")
        try ImageDiskTestSupport.seed(existing, bytes: 4)
        let access = ImageDiskTestAccess()
        let source = ImageArtworkTestSource()
        let preparer = ImageArtworkTestPreparer()
        let store = ImageCacheStore(maxDiskBytes: ImageArtworkTestSupport.png.count - 1,
            directory: directory, source: .local { await source.load($0) },
            preparer: preparer, diskAccess: access)
        _ = try await store.preparedImage(for: ImageArtworkTestSupport.url,
                                         target: ImageArtworkTestSupport.target)
        let otherSize = try #require(ImagePixelSize(pixelsWide: 32, pixelsHigh: 64))
        _ = try await store.preparedImage(for: ImageArtworkTestSupport.url, target: otherSize)
        #expect(await source.count(ImageArtworkTestSupport.url) == 1)
        #expect(await preparer.count == 2)
        #expect(access.snapshot().inventoryCalls == 0)
        #expect(access.snapshot().writeCalls == 0)
        #expect(access.snapshot().deleteCalls == 0)
        #expect(try Data(contentsOf: existing) == Data(repeating: 9, count: 4))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["existing.img"])
    }

    @Test func originalExactlyAtBudgetIsAdmitted() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let payload = Data(repeating: 1, count: 4)
        let store = ImageCacheStore(maxDiskBytes: 4, directory: directory, source: .local { _ in payload })
        #expect(try await store.data(for: ImageArtworkTestSupport.url) == payload)
        let file = ImageDiskTestSupport.file(for: ImageArtworkTestSupport.url, in: directory)
        #expect(try Data(contentsOf: file) == payload)
        #expect(await store.knownDiskBytes == 4)
        #expect(await store.diskStatistics.deleteAttempts == 0)
    }

    @Test func injectedDiskAccessDoesNotBypassTheLiveSourceGate() async {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let access = ImageDiskTestAccess()
        let store = ImageCacheStore(directory: directory, diskAccess: access)
        #expect(DataSafetyRuntime.requiresIsolation)
        await #expect(throws: DataSafetyIsolationError.self) {
            try await store.data(for: ImageArtworkTestSupport.url)
        }
        #expect(access.snapshot().inventoryCalls == 0)
        #expect(access.snapshot().writeCalls == 0)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }
}
