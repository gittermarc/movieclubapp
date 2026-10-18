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
        let running = Task {
            try await performPersistenceTestIO { try writer.writeImmediately(old, to: url) }
        }
        var checkpoint: Task<Void, any Error>?
        do {
            try await disk.operationGate.whileHeld(operation: running) {
                let checkpointStarted = TestEventCounter()
                checkpoint = Task {
                    try await performPersistenceTestIO {
                        checkpointStarted.increment()
                        try writer.writeImmediately(current, to: url)
                    }
                }
                try await checkpointStarted.wait()
                #expect(disk.operationGate.completed.value == 0)
                #expect(disk.writes.isEmpty)
            }
            let pendingCheckpoint = try #require(checkpoint)
            try await pendingCheckpoint.value
        } catch {
            // The first operation is already drained by whileHeld. Drain the
            // second queue caller before the directory can be deallocated.
            disk.operationGate.release()
            _ = try? await checkpoint?.value
            throw error
        }

        let persisted = try writer.readDataIfPresent(at: url)
        #expect(persisted == current)
        #expect(disk.writes == [old, current])
    }
}

nonisolated private final class PersistenceRunningWriteTestFileAccess: PersistenceFileAccess, @unchecked Sendable {
    let operationGate = TestFileOperationGate()
    private let lock = NSLock()
    private var completed: [Data] = []
    private let base = AtomicPersistenceFileAccess()

    var writes: [Data] { lock.withLock { completed } }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        if data == Data("old".utf8) {
            defer { operationGate.completed.increment() }
            try operationGate.hold()
            try base.writeDataAtomically(data, to: url)
            lock.withLock { completed.append(data) }
            return
        }
        try base.writeDataAtomically(data, to: url)
        lock.withLock { completed.append(data) }
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        try base.removeDirectoryIfPresent(at: url)
    }
}

/// queue.sync inside the production writer may execute on its caller's thread.
/// Run that synchronous API on GCD, never on a cooperative Task.detached worker.
nonisolated private func performPersistenceTestIO<Value: Sendable>(
    _ operation: @escaping @Sendable () throws -> Value
) async throws -> Value {
    try await withCheckedThrowingContinuation { continuation in
        DispatchQueue.global(qos: .userInitiated).async {
            continuation.resume(with: Result { try operation() })
        }
    }
}
