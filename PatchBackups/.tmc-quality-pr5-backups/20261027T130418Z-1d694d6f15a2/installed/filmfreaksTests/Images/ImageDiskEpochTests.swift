import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ImageDiskEpochTests {
    @Test func heldOldMaintenanceAdmissionCannotTouchANewSameNameFileOrFlight() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let newBytes = Data(repeating: 2, count: 4)
        let source = ImageDiskEpochTestSource(fallback: newBytes)
        let store = ImageCacheStore(maxDiskBytes: 4, directory: directory,
                                   source: .local { await source.load($0) })
        let url = ImageArtworkTestSupport.url
        let old = Task { try await store.data(for: url) }
        await source.waitForRequests(1)
        await store.removeAll()
        let current = Task { try await store.data(for: url) }
        await source.waitForRequests(2)

        // Maintenance has no suspension point inside the cache actor. Hold the
        // old result immediately before admission instead of inventing an async
        // scan. It must never acquire mutation rights after this epoch change.
        await source.release(1, with: Data(repeating: 1, count: 4))
        await #expect(throws: CancellationError.self) { try await old.value }
        #expect(await store.diskStatistics.fullInventories == 0)
        #expect(await source.count == 2)

        await source.release(2, with: newBytes)
        #expect(try await current.value == newBytes)
        #expect(try await store.data(for: url) == newBytes)
        #expect(await source.count == 2)
        let file = ImageDiskTestSupport.file(for: url, in: directory)
        #expect(try Data(contentsOf: file) == newBytes)
        #expect(await store.knownDiskBytes == 4)
        #expect(await store.diskStatistics.fullInventories == 1)
    }

    @Test func lateOldResultCannotDeleteAlreadyWrittenNewEpochFile() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let newBytes = Data(repeating: 2, count: 4)
        let source = ImageDiskEpochTestSource(fallback: newBytes)
        let store = ImageCacheStore(maxDiskBytes: 4, directory: directory,
                                   source: .local { await source.load($0) })
        let url = ImageArtworkTestSupport.url
        let old = Task { try await store.data(for: url) }
        await source.waitForRequests(1)
        await store.removeAll()
        let current = Task { try await store.data(for: url) }
        await source.waitForRequests(2)
        await source.release(2, with: newBytes)
        #expect(try await current.value == newBytes)
        await source.release(1, with: Data(repeating: 1, count: 4))
        await #expect(throws: CancellationError.self) { try await old.value }
        let file = ImageDiskTestSupport.file(for: url, in: directory)
        #expect(try Data(contentsOf: file) == newBytes)
        #expect(try await store.data(for: url) == newBytes)
        #expect(await source.count == 2)
        #expect(await store.diskStatistics.fullInventories == 1)
        #expect(await store.diskStatistics.deleteAttempts == 0)
    }
}

private actor ImageDiskEpochTestSource {
    private let fallback: Data
    private(set) var count = 0
    private var pending: [Int: CheckedContinuation<Data, Never>] = [:]
    private var starts: [(Int, CheckedContinuation<Void, Never>)] = []

    init(fallback: Data) { self.fallback = fallback }

    func load(_ url: URL) async -> Data {
        count += 1
        let request = count
        guard request <= 2 else { return fallback }
        return await withCheckedContinuation { continuation in
            pending[request] = continuation
            let ready = starts.filter { $0.0 <= request }
            starts.removeAll { $0.0 <= request }
            ready.forEach { $0.1.resume() }
        }
    }

    func waitForRequests(_ desired: Int) async {
        if count >= desired { return }
        await withCheckedContinuation { starts.append((desired, $0)) }
    }

    func release(_ request: Int, with data: Data) {
        pending.removeValue(forKey: request)?.resume(returning: data)
    }
}
