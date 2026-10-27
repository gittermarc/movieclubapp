import Dispatch
import Foundation
import Synchronization
import Testing
@testable import filmfreaks

nonisolated struct ImageDiskSerializedMaintenanceTests {
    @Test func heldSynchronousInventorySerializesClearBeforeTheNextSameNameWrite() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let access = ImageDiskHeldInventoryAccess(directory: directory)
        defer { access.release() }
        let source = ImageArtworkTestSource(payload: Data(repeating: 1, count: 4))
        let store = ImageCacheStore(maxDiskBytes: 4, directory: directory,
            source: .local { await source.load($0) }, diskAccess: access)
        let url = ImageArtworkTestSupport.url
        let old = Task { try await store.data(for: url) }
        var inventoryStarted = access.started.makeAsyncIterator()
        _ = await inventoryStarted.next()

        let clearRequested = AsyncStream<Void>.makeStream()
        let clear = Task {
            clearRequested.continuation.yield(Void())
            await store.removeAll()
        }
        var request = clearRequested.stream.makeAsyncIterator()
        _ = await request.next()
        // The old scan is really held while clear is requested. It cannot yield
        // its actor turn to clear; all its file mutations must precede clear.
        access.release()
        #expect(try await old.value == Data(repeating: 1, count: 4))
        await clear.value
        clearRequested.continuation.finish()
        #expect(access.events == ["inventory-start", "inventory-end", "write", "clear"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)

        _ = try await store.data(for: url)
        let sameNameFile = ImageDiskTestSupport.file(for: url, in: directory)
        #expect(try Data(contentsOf: sameNameFile) == Data(repeating: 1, count: 4))
        #expect(await source.count(url) == 2)
        #expect(await store.diskStatistics.fullInventories == 2)
        #expect(access.events == ["inventory-start", "inventory-end", "write", "clear",
                                  "inventory-start", "inventory-end", "write"])
    }
}

/// Blocking is deliberately limited to this test fixture. Production IO has no
/// asynchronous scan or separate mutation executor that could outlive its turn.
private nonisolated final class ImageDiskHeldInventoryAccess: ImageCacheDiskAccess {
    private nonisolated struct State: Sendable {
        var hold = true
        var events: [String] = []
    }

    private let directory: URL
    private let live = LiveImageCacheDiskAccess()
    private let state = Mutex(State())
    private let gate = DispatchSemaphore(value: 0)
    let started: AsyncStream<Void>
    private let start: AsyncStream<Void>.Continuation

    init(directory: URL) {
        self.directory = directory
        let pair = AsyncStream<Void>.makeStream()
        started = pair.stream
        start = pair.continuation
    }

    var events: [String] { state.withLock { $0.events } }
    func release() { gate.signal() }
    func createDirectory(at directory: URL) throws { try live.createDirectory(at: directory) }

    func inventory(in directory: URL) throws -> [ImageCacheDiskEntry] {
        let shouldHold = state.withLock { value in
            value.events.append("inventory-start")
            let hold = value.hold
            value.hold = false
            return hold
        }
        if shouldHold {
            start.yield(Void())
            gate.wait()
        }
        let result = try live.inventory(in: directory)
        state.withLock { $0.events.append("inventory-end") }
        return result
    }

    func entry(at file: URL) throws -> ImageCacheDiskEntry? { try live.entry(at: file) }
    func read(from file: URL) throws -> Data { try live.read(from: file) }
    func touch(_ file: URL, at date: Date) throws { try live.touch(file, at: date) }

    func write(_ data: Data, to file: URL) throws {
        try live.write(data, to: file)
        state.withLock { $0.events.append("write") }
    }

    func remove(_ file: URL) throws {
        try live.remove(file)
        if file == directory { state.withLock { $0.events.append("clear") } }
    }
}
