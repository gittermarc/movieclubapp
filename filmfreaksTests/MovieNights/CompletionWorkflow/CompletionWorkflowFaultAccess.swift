import Foundation
@testable import filmfreaks

/// Real files under one DataSafetyResources root, with exact, one-shot faults.
/// No synchronous waits or production filesystem/defaults access.
nonisolated final class CompletionWorkflowFaultAccess: PersistenceFileAccess, RatingDraftFileAccess, @unchecked Sendable {
    nonisolated enum Fault: Error { case write, readBack, remove }
    private let lock = NSLock()
    private let base = AtomicPersistenceFileAccess()
    private var target: String?
    private var remainingWrites = 0
    private var failReadBack = false
    private var readBackArmed = false
    private var failRemoval = false

    func failWrite(_ file: String, occurrence: Int = 1, readBack: Bool = false) {
        lock.withLock {
            target = file
            remainingWrites = occurrence
            failReadBack = readBack
        }
    }

    func failNextRemoval() { lock.withLock { failRemoval = true } }

    func reset() {
        lock.withLock {
            target = nil; remainingWrites = 0; readBackArmed = false; failReadBack = false; failRemoval = false
        }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        let fail = lock.withLock { () -> Bool in
            guard readBackArmed, url.lastPathComponent == target else { return false }
            readBackArmed = false
            return true
        }
        if fail { throw Fault.readBack }
        return try base.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        let fault = lock.withLock { () -> (Bool, Bool) in
            guard url.lastPathComponent == target, remainingWrites > 0 else { return (false, false) }
            remainingWrites -= 1
            guard remainingWrites == 0 else { return (false, false) }
            return (!failReadBack, failReadBack)
        }
        if fault.0 { throw Fault.write }
        try base.writeDataAtomically(data, to: url)
        if fault.1 { lock.withLock { readBackArmed = true } }
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        let fail = lock.withLock { () -> Bool in
            guard failRemoval else { return false }
            failRemoval = false
            return true
        }
        if fail { throw Fault.remove }
        try base.removeDirectoryIfPresent(at: url)
    }

    func removeFileIfPresent(at url: URL) throws { try removeDirectoryIfPresent(at: url) }

    var nightAccess: MovieNightFileAccess {
        .init(read: { [self] in try readDataIfPresent(at: $0) },
              write: { [self] in try writeDataAtomically($0, to: $1) })
    }
}
