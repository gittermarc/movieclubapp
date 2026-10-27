import Dispatch
import Foundation
import Synchronization
import Testing
@testable import filmfreaks

@MainActor
struct SettingsCacheSizeWorkerTests {
    @Test func fileEnumerationActuallyRunsOffMainWhenStartedOnMainActor() async throws {
        #expect(Thread.isMainThread)
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let image = root.appendingPathComponent("ImageCacheStore", isDirectory: true)
        let metadata = root.appendingPathComponent("TMDbMetadata", isDirectory: true)
        try FileManager.default.createDirectory(at: image, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: metadata, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 12).write(to: image.appendingPathComponent("cover.img"))
        try Data(repeating: 2, count: 8).write(to: metadata.appendingPathComponent("metadata.json"))
        let worker = SettingsCacheSizeWorker(read: {
            #expect(!Thread.isMainThread)
            // The synchronous enumeration and resource-value reads stay in this same queue block.
            return SettingsCacheSizeCalculator(cachesDirectory: root).measure()
        })

        let result = await worker.measure()
        #expect(result == .complete(bytes: 20))
        #expect(Thread.isMainThread)
    }

    @Test func mainActorRemainsAvailableDuringHeldReadAndCancelledQueuedReadDoesNoIO() async {
        let gate = DispatchSemaphore(value: 0)
        let started = AsyncStream<Void>.makeStream()
        let calls = WorkerReadCalls()
        let worker = SettingsCacheSizeWorker(read: {
            calls.increment()
            started.continuation.yield(Void())
            gate.wait()
            return .complete(bytes: 17)
        })
        let first = Task { await worker.measure() }
        var iterator = started.stream.makeAsyncIterator()
        _ = await iterator.next()
        // Reaching this MainActor statement while IO is held proves the UI executor is free.
        #expect(Thread.isMainThread)
        #expect(calls.count == 1)
        let obsolete = Task { await worker.measure() }
        obsolete.cancel()
        gate.signal()
        let firstResult = await first.value
        let obsoleteResult = await obsolete.value
        #expect(firstResult == .complete(bytes: 17))
        #expect(obsoleteResult == nil)
        #expect(calls.count == 1)
        started.continuation.finish()
    }

    @Test func cancellingRunningReadDiscardsItsCompletion() async {
        let gate = DispatchSemaphore(value: 0)
        let started = AsyncStream<Void>.makeStream()
        let worker = SettingsCacheSizeWorker(read: {
            started.continuation.yield(Void())
            gate.wait()
            return .complete(bytes: 999)
        })
        let task = Task { await worker.measure() }
        var iterator = started.stream.makeAsyncIterator()
        _ = await iterator.next()
        task.cancel()
        gate.signal()
        let result = await task.value
        #expect(result == nil)
        started.continuation.finish()
    }

    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-cache-worker-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
}

private nonisolated final class WorkerReadCalls: Sendable {
    private let calls = Mutex(0)
    var count: Int { calls.withLock { $0 } }
    func increment() { calls.withLock { $0 += 1 } }
}
