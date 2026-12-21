import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

@MainActor
struct LocalPreparedImageRaceTests {
    @Test func probeFinishesWhileTheRegularIdenticalDownloadIsStillHeld() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = ImageArtworkTestSupport.url
        let target = ImageArtworkTestSupport.target
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let source = ImageArtworkTestSource()
        let store = ImageCacheStore(directory: directory, source: .local { request in
            let data = await source.load(request)
            await gate.wait()
            return data
        }, preparer: ImagePreparationWorker())
        let regular = Task { try await store.preparedImage(for: url, target: target) }
        try await dataSafetyEventually("The regular source must be in flight") { gate.isHolding }
        var returned = false
        let probe = Task { @MainActor in
            defer { returned = true }
            return try await store.localPreparedImage(for: [url], target: target)
        }
        try await dataSafetyEventually("The local miss must not join either flight") { returned }
        let miss = try await probe.value
        #expect(miss == nil)
        #expect(gate.pendingWaitCount == 1)
        #expect(await source.count(url) == 1)
        gate.release()
        let completed = try await regular.value
        let local = try await store.localPreparedImage(for: [url], target: target)
        let reused = try #require(local)
        #expect(reused.image === completed.image)
        #expect(await source.count(url) == 1)
    }

    @Test(arguments: [false, true])
    func cancellationAndClearRejectEvenANonCooperativeDecoder(clear: Bool) async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = ImageArtworkTestSupport.url
        let file = ImageDiskTestSupport.file(for: url, in: directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try ImageArtworkTestSupport.png.write(to: file)
        let target = ImageArtworkTestSupport.target
        let bitmap = try await ImagePreparationWorker().prepare(ImageArtworkTestSupport.png, target: target)
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let source = ImageArtworkTestSource()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) },
            preparer: HeldLocalPreparer(gate: gate, bitmap: bitmap))
        let old = Task { try await store.localPreparedImage(for: [url], target: target) }
        try await dataSafetyEventually("The local decode must reach its gate") { gate.isHolding }
        if clear {
            await store.removeAll()
        } else {
            old.cancel()
            try FileManager.default.removeItem(at: file)
        }
        gate.release()
        await #expect(throws: CancellationError.self) { try await old.value }
        let miss = try await store.localPreparedImage(for: [url], target: target)
        #expect(miss == nil)
        #expect(await source.count(url) == 0)
    }

    @Test func clearDuringMetadataLookupPreventsReadingANewSameNameEntry() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = ImageArtworkTestSupport.url
        let target = ImageArtworkTestSupport.target
        let access = ImageDiskTestAccess()
        let source = ImageArtworkTestSource()
        let store = ImageCacheStore(directory: directory, source: .local { await source.load($0) },
                                    preparer: ImagePreparationWorker(), diskAccess: access)
        let earlier = try await store.localReadEpoch()
        await store.removeAll()
        try ImageArtworkTestSupport.png.write(to: ImageDiskTestSupport.file(for: url, in: directory))
        await #expect(throws: CancellationError.self) {
            try await store.localPreparedImage(for: [url], target: target, expectedEpoch: earlier)
        }
        #expect(access.snapshot().probeCalls == 0)
        let current = try await store.localReadEpoch()
        let valid = try await store.localPreparedImage(for: [url], target: target, expectedEpoch: current)
        #expect(valid != nil)
        #expect(await source.count(url) == 0)
    }
}

private nonisolated struct HeldLocalPreparer: ImagePreparing {
    let gate: SnapshotBuildTestGate
    let bitmap: PreparedImageBitmap

    func prepare(_ data: Data, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        await gate.wait()
        return bitmap
    }
}
