import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ImageDiskMaintenanceTests {
    @Test func manyDownloadsUnderBudgetPerformOneFullInventory() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let access = ImageDiskTestAccess()
        let payload = Data(repeating: 1, count: 7)
        let source = ImageArtworkTestSource(payload: payload)
        let store = ImageCacheStore(maxDiskBytes: 4096, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access,
            now: { ImageDiskTestSupport.recent })
        for index in 0..<64 {
            let url = ImageArtworkTestSupport.url.appendingPathComponent(String(index))
            #expect(try await store.data(for: url) == payload)
            #expect(await source.count(url) == 1)
        }
        let statistics = await store.diskStatistics
        #expect(statistics.fullInventories == 1)
        #expect(statistics.reconciliationReads == 0)
        #expect(statistics.deleteAttempts == 0)
        #expect(await store.knownDiskBytes == 448)
        #expect(access.snapshot().inventoryCalls == 1)
        #expect(access.snapshot().writeCalls == 64)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).count == 64)
    }

    @Test func coldStockIsCountedOnceAndPressureRemovesTheActualOldestFile() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let oldest = directory.appendingPathComponent("oldest.img")
        let newer = directory.appendingPathComponent("newer.img")
        try ImageDiskTestSupport.seed(oldest, bytes: 4)
        try ImageDiskTestSupport.seed(newer, bytes: 4, date: Date(timeIntervalSince1970: 2))
        let source = ImageArtworkTestSource(payload: Data(repeating: 1, count: 4))
        let access = ImageDiskTestAccess()
        let store = ImageCacheStore(maxDiskBytes: 10, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access,
            now: { ImageDiskTestSupport.recent })
        _ = try await store.data(for: ImageArtworkTestSupport.url)
        #expect(!FileManager.default.fileExists(atPath: oldest.path))
        #expect(FileManager.default.fileExists(atPath: newer.path))
        #expect(await store.knownDiskBytes == 8)
        let statistics = await store.diskStatistics
        #expect(statistics.fullInventories == 1)
        #expect(statistics.deleteAttempts == 1)
        #expect(statistics.reconciliationReads == 0)
        _ = try await store.data(for: ImageArtworkTestSupport.url.appendingPathComponent("second"))
        #expect(access.snapshot().inventoryCalls == 1)
        #expect(!FileManager.default.fileExists(atPath: newer.path))
        #expect(await store.knownDiskBytes == 8)
    }

    @Test func actualDiskHitRefreshesRecencyWithoutAnotherInventory() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = ImageArtworkTestSupport.url
        let hit = ImageDiskTestSupport.file(for: url, in: directory)
        let other = directory.appendingPathComponent("other.img")
        try ImageDiskTestSupport.seed(hit, bytes: 4)
        try ImageDiskTestSupport.seed(other, bytes: 4, date: Date(timeIntervalSince1970: 2))
        let source = ImageArtworkTestSource(payload: Data(repeating: 1, count: 4))
        let store = ImageCacheStore(maxDiskBytes: 8, directory: directory,
            source: .local { await source.load($0) }, now: { ImageDiskTestSupport.recent })
        #expect(try await store.data(for: url) == Data(repeating: 9, count: 4))
        _ = try await store.data(for: url.appendingPathComponent("new"))
        #expect(await source.count(url) == 0)
        #expect(FileManager.default.fileExists(atPath: hit.path))
        #expect(!FileManager.default.fileExists(atPath: other.path))
        #expect(await store.diskStatistics.fullInventories == 1)
    }

    @Test func equalRecencyEvictsByLexicalFilename() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = directory.appendingPathComponent("a.img")
        let second = directory.appendingPathComponent("b.img")
        try ImageDiskTestSupport.seed(second, bytes: 4)
        try ImageDiskTestSupport.seed(first, bytes: 4)
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 8)
        #expect(inventory.store(Data(repeating: 1, count: 4), at: directory.appendingPathComponent("c.img")) == .written)
        #expect(!FileManager.default.fileExists(atPath: first.path))
        #expect(FileManager.default.fileExists(atPath: second.path))
        #expect(inventory.totalBytes == 8)
        #expect(inventory.statistics.deleteAttempts == 1)
    }

    @Test func replacementsSubtractThePreviousSizeExactlyOnce() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("replace.img")
        try ImageDiskTestSupport.seed(file, bytes: 8)
        try ImageDiskTestSupport.seed(directory.appendingPathComponent("other.img"), bytes: 4)
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 20)
        #expect(inventory.store(Data(repeating: 1, count: 3), at: file) == .written)
        #expect(inventory.totalBytes == 7)
        #expect(inventory.store(Data(repeating: 2, count: 9), at: file) == .written)
        #expect(inventory.totalBytes == 13)
        #expect(try Data(contentsOf: file) == Data(repeating: 2, count: 9))
        #expect(inventory.statistics.fullInventories == 1)
        #expect(inventory.statistics.deleteAttempts == 0)
    }
}
