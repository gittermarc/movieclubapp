import Foundation
@testable import filmfreaks

nonisolated final class PersistenceCheckpointTestFileAccess: PersistenceFileAccess, @unchecked Sendable {
    nonisolated enum Failure: Error { case write }
    private let lock = NSLock()
    private var shouldFailWrites = false
    private let base = AtomicPersistenceFileAccess()

    var failWrites: Bool {
        get { lock.withLock { shouldFailWrites } }
        set { lock.withLock { shouldFailWrites = newValue } }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        if failWrites { throw Failure.write }
        try base.writeDataAtomically(data, to: url)
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        try base.removeDirectoryIfPresent(at: url)
    }
}
