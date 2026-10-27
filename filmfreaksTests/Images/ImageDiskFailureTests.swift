import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ImageDiskFailureTests {
    @Test func failedReplacementRetainsOldBytesAndSuccessfulNetworkAndRAMResult() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = ImageArtworkTestSupport.url
        let file = ImageDiskTestSupport.file(for: url, in: directory)
        try ImageDiskTestSupport.seed(file, bytes: 8)
        let access = ImageDiskTestAccess()
        access.configure {
            $0.failedReads.insert(file)
            $0.failedWrites.insert(file)
        }
        let payload = Data(repeating: 1, count: 3)
        let source = ImageArtworkTestSource(payload: payload)
        let store = ImageCacheStore(maxDiskBytes: 20, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access)
        #expect(try await store.data(for: url) == payload)
        #expect(try await store.data(for: url) == payload)
        #expect(await source.count(url) == 1)
        #expect(await store.knownDiskBytes == 8)
        #expect(try Data(contentsOf: file) == Data(repeating: 9, count: 8))
        #expect(access.snapshot().writeCalls == 1)
        #expect(await store.diskStatistics.deleteAttempts == 0)
    }

    @Test func failedDeletesKeepActualBytesAndUseOneBoundedPass() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = directory.appendingPathComponent("old.img")
        let new = directory.appendingPathComponent("new.img")
        try ImageDiskTestSupport.seed(old, bytes: 6)
        let access = ImageDiskTestAccess()
        access.configure { $0.failAllDeletes = true }
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 8, access: access)
        #expect(inventory.store(Data(repeating: 1, count: 6), at: new) == .written)
        #expect(inventory.totalBytes == 12)
        #expect(try Data(contentsOf: old).count == 6)
        #expect(try Data(contentsOf: new).count == 6)
        #expect(inventory.statistics.fullInventories == 1)
        #expect(inventory.statistics.deleteAttempts == 2)
        #expect(inventory.statistics.reconciliationReads == 2)
        #expect(access.snapshot().deleteCalls == 2)
    }

    @Test func failedDeleteAndUnknownProbeNeverPretendThatTheFileIsAbsent() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let old = directory.appendingPathComponent("old.img")
        let new = directory.appendingPathComponent("new.img")
        try ImageDiskTestSupport.seed(old, bytes: 6)
        let access = ImageDiskTestAccess()
        access.configure {
            $0.failAllDeletes = true
            $0.failedProbes = [old, new]
        }
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 8, access: access)
        #expect(inventory.store(Data(repeating: 1, count: 6), at: new) == .written)
        #expect(inventory.totalBytes == 12)
        #expect(inventory.statistics.reconciliationReads == 2)
        #expect(inventory.statistics.deleteAttempts == 2)
    }

    @Test func externalRemovalDuringPressureIsConfirmedWithoutAFullRescan() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let removed = directory.appendingPathComponent("a.img")
        let retained = directory.appendingPathComponent("b.img")
        let new = directory.appendingPathComponent("c.img")
        try ImageDiskTestSupport.seed(removed, bytes: 4)
        try ImageDiskTestSupport.seed(retained, bytes: 4)
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 8)
        inventory.recordHit(retained, bytes: 4)
        try FileManager.default.removeItem(at: removed)
        #expect(inventory.store(Data(repeating: 1, count: 4), at: new) == .written)
        #expect(inventory.totalBytes == 8)
        #expect(FileManager.default.fileExists(atPath: retained.path))
        #expect(FileManager.default.fileExists(atPath: new.path))
        #expect(inventory.statistics.fullInventories == 1)
        #expect(inventory.statistics.reconciliationReads == 1)
        #expect(inventory.statistics.deleteAttempts == 1)
    }

    @Test func knownReadFailureReconcilesOnlyThatPath() throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let removed = directory.appendingPathComponent("a.img")
        let retained = directory.appendingPathComponent("b.img")
        try ImageDiskTestSupport.seed(removed, bytes: 4)
        try ImageDiskTestSupport.seed(retained, bytes: 4)
        var inventory = ImageDiskTestSupport.inventory(directory, budget: 8)
        inventory.recordHit(retained, bytes: 4)
        try FileManager.default.removeItem(at: removed)
        inventory.recordReadFailure(removed)
        inventory.recordReadFailure(removed)
        #expect(inventory.totalBytes == 4)
        #expect(inventory.statistics.fullInventories == 1)
        #expect(inventory.statistics.reconciliationReads == 1)
    }

    @Test func failedInventoryIsNotRetriedAndDoesNotBreakNetworkOrRAM() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let existing = directory.appendingPathComponent("existing.img")
        try ImageDiskTestSupport.seed(existing, bytes: 7)
        let access = ImageDiskTestAccess()
        access.configure { $0.failInventory = true }
        let payload = Data(repeating: 1, count: 4)
        let source = ImageArtworkTestSource(payload: payload)
        let store = ImageCacheStore(maxDiskBytes: 20, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access)
        for index in 0..<8 {
            let url = ImageArtworkTestSupport.url.appendingPathComponent(String(index))
            #expect(try await store.data(for: url) == payload)
            #expect(try await store.data(for: url) == payload)
            #expect(await source.count(url) == 1)
        }
        #expect(access.snapshot().inventoryCalls == 1)
        #expect(access.snapshot().writeCalls == 0)
        #expect(access.snapshot().deleteCalls == 0)
        #expect(await store.diskStatistics.fullInventories == 1)
        #expect(try Data(contentsOf: existing).count == 7)
    }

    @Test func failedClearRecountsSurvivingFilesOnceInTheNewEpoch() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let access = ImageDiskTestAccess()
        let source = ImageArtworkTestSource(payload: Data(repeating: 1, count: 6))
        let store = ImageCacheStore(maxDiskBytes: 10, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access,
            now: { ImageDiskTestSupport.recent })
        let oldURL = ImageArtworkTestSupport.url
        let newURL = oldURL.appendingPathComponent("new")
        _ = try await store.data(for: oldURL)
        let oldFile = ImageDiskTestSupport.file(for: oldURL, in: directory)
        access.configure { $0.failedDeletes.insert(directory) }
        await store.removeAll()
        #expect(FileManager.default.fileExists(atPath: oldFile.path))
        _ = try await store.data(for: newURL)
        #expect(await store.diskStatistics.fullInventories == 2)
        #expect(await store.knownDiskBytes == 6)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).count == 1)
    }
}
