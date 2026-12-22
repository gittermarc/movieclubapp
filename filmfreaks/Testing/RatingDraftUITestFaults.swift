#if DEBUG
import Foundation

/// Only the submitted Movie cache fails; separate draft persistence stays writable.
nonisolated final class RatingDraftUITestCacheFileAccess: PersistenceFileAccess, @unchecked Sendable {
    private let lock = NSLock()
    private var failsWrites = false
    private let base = AtomicPersistenceFileAccess()
    private var writes = 0

    var writeAttempts: Int { lock.withLock { writes } }

    func setFailWrites(_ value: Bool) {
        lock.lock()
        failsWrites = value
        lock.unlock()
    }

    func readDataIfPresent(at url: URL) throws -> Data? { try base.readDataIfPresent(at: url) }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        lock.lock()
        writes += 1
        let shouldFail = failsWrites
        lock.unlock()
        if shouldFail { throw CocoaError(.fileWriteNoPermission) }
        try base.writeDataAtomically(data, to: url)
    }

    func removeDirectoryIfPresent(at url: URL) throws { try base.removeDirectoryIfPresent(at: url) }
}

@MainActor
final class RatingDraftUITestOfflineTransport: RatingCloudTransport {
    func send(_ mutation: RatingCloudMutation) async throws -> RatingCloudOutcome {
        // The network predicate is always false. Accidental calls stay local too.
        throw URLError(.notConnectedToInternet)
    }
}
#endif
