import Foundation

/// Synchronous invalidation linearizes with the actual disk commit. Selection
/// changes invalidate in willSet, including A -> B -> A. The lock protects only
/// this one bit and a synchronous IO turn; no async work runs under the lock.
nonisolated final class MovieNightCompletionPermit: @unchecked Sendable {
    private let lock = NSLock()
    private var valid = true

    var isValid: Bool {
        lock.lock()
        defer { lock.unlock() }
        return valid
    }

    func invalidate() {
        lock.lock()
        defer { lock.unlock() }
        valid = false
    }

    func whileValid<T>(_ operation: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        guard valid else { throw MovieNightCompletionError.superseded }
        return try operation()
    }
}
