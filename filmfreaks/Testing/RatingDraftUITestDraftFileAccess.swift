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
    private var onHeldWrite: (@Sendable () -> Void)?
    private var holdsRemovals = false
    private var onHeldRemoval: (@Sendable () -> Void)?
    private var mutations = 0

    var mutationAttempts: Int { lock.withLock { mutations } }

    func setFailWrites(_ value: Bool) {
        lock.lock()
        failsWrites = value
        lock.unlock()
    }

    func holdCheckpoints(onHeldWrite: (@Sendable () -> Void)? = nil) {
        lock.lock()
        holdsWrites = true
        self.onHeldWrite = onHeldWrite
        lock.unlock()
    }

    func holdCleanup(onHeldRemoval: (@Sendable () -> Void)? = nil) {
        lock.lock()
        holdsRemovals = true
        self.onHeldRemoval = onHeldRemoval
        lock.unlock()
    }

    func releaseOperations() {
        lock.lock()
        holdsWrites = false
        onHeldWrite = nil
        holdsRemovals = false
        onHeldRemoval = nil
        lock.unlock()
        writeGate.signal()
        removalGate.signal()
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        lock.lock()
        mutations += 1
        let shouldWait = holdsWrites
        let shouldFail = failsWrites
        let notify = onHeldWrite
        lock.unlock()
        if shouldWait { notify?() }
        if shouldWait, writeGate.wait(timeout: .now() + 25) == .timedOut {
            throw CocoaError(.fileWriteUnknown)
        }
        if shouldFail { throw CocoaError(.fileWriteNoPermission) }
        try base.writeDataAtomically(data, to: url)
    }

    func removeFileIfPresent(at url: URL) throws {
        lock.lock()
        mutations += 1
        let shouldWait = holdsRemovals
        let notify = onHeldRemoval
        lock.unlock()
        if shouldWait { notify?() }
        if shouldWait, removalGate.wait(timeout: .now() + 25) == .timedOut {
            throw CocoaError(.fileWriteUnknown)
        }
        try base.removeFileIfPresent(at: url)
    }
}
#endif
