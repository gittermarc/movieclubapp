#if DEBUG
import Foundation

/// Gates only the draft disk queue. The main actor and production controls stay
/// responsive while a UI test exercises an unfinished checkpoint or cleanup.
nonisolated final class RatingDraftUITestDraftFileAccess: RatingDraftFileAccess, @unchecked Sendable {
    private let lock = NSLock()
    private let writeGate = DispatchSemaphore(value: 0)
    private let removalGate = DispatchSemaphore(value: 0)
    private let base = AtomicRatingDraftFileAccess()
    private var failsWrites = false
    private var holdsWrites = false
    private var holdsRemovals = false

    func setFailWrites(_ value: Bool) {
        lock.lock()
        failsWrites = value
        lock.unlock()
    }

    func holdCheckpoints() {
        lock.lock()
        holdsWrites = true
        lock.unlock()
    }

    func holdCleanup() {
        lock.lock()
        holdsRemovals = true
        lock.unlock()
    }

    func releaseOperations() {
        lock.lock()
        holdsWrites = false
        holdsRemovals = false
        lock.unlock()
        writeGate.signal()
        removalGate.signal()
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        lock.lock()
        let shouldWait = holdsWrites
        let shouldFail = failsWrites
        lock.unlock()
        if shouldWait, writeGate.wait(timeout: .now() + 25) == .timedOut {
            throw CocoaError(.fileWriteUnknown)
        }
        if shouldFail { throw CocoaError(.fileWriteNoPermission) }
        try base.writeDataAtomically(data, to: url)
    }

    func removeFileIfPresent(at url: URL) throws {
        lock.lock()
        let shouldWait = holdsRemovals
        lock.unlock()
        if shouldWait, removalGate.wait(timeout: .now() + 25) == .timedOut {
            throw CocoaError(.fileWriteUnknown)
        }
        try base.removeFileIfPresent(at: url)
    }
}
#endif
