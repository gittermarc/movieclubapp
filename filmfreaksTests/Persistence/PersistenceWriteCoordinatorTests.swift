import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PersistenceWriteCoordinatorTests {
    @Test func checkpointWaitsForOlderRunningWriteBeforeCommitting() async throws {
        let directory = try TemporaryDirectory()
        let url = directory.url.appendingPathComponent("snapshot.json")
        let disk = PersistenceRunningWriteTestFileAccess()
        let writer = PersistenceWriteCoordinator(fileAccess: disk)
        let old = Data("old".utf8)
        let current = Data("current".utf8)
        let running = Task.detached { try writer.writeImmediately(old, to: url) }
        let entered = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(entered)
        guard entered else {
            disk.release.signal()
            try await running.value
            return
        }
        let checkpointStarted = DispatchSemaphore(value: 0)
        let checkpoint = Task.detached {
            checkpointStarted.signal()
            try writer.writeImmediately(current, to: url)
        }
        _ = await Task.detached { checkpointStarted.wait(timeout: .now() + 2) }.value
        disk.release.signal()
        try await running.value
        try await checkpoint.value

        let persisted = try writer.readDataIfPresent(at: url)
        #expect(persisted == current)
        #expect(disk.writes == [old, current])
    }
}

nonisolated private final class PersistenceRunningWriteTestFileAccess: PersistenceFileAccess, @unchecked Sendable {
    let started = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private var completed: [Data] = []
    private let base = AtomicPersistenceFileAccess()

    var writes: [Data] { lock.withLock { completed } }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        if data == Data("old".utf8) {
            started.signal()
            guard release.wait(timeout: .now() + 2) == .success else { throw CancellationError() }
        }
        try base.writeDataAtomically(data, to: url)
        lock.withLock { completed.append(data) }
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        try base.removeDirectoryIfPresent(at: url)
    }
}
