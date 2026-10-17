import Foundation

/// CloudKit calls record callbacks independently of the page completion. A single
/// failed record makes the page non-authoritative, even if query completion succeeds.
nonisolated final class CloudKitQueryPageAccumulator<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [Value] = []
    private var firstError: (any Error)?

    func append(_ result: Result<Value, any Error>) {
        lock.lock()
        defer { lock.unlock() }
        switch result {
        case .success(let value): values.append(value)
        case .failure(let error):
            if firstError == nil { firstError = error }
        }
    }

    func snapshot() throws -> [Value] {
        lock.lock()
        defer { lock.unlock() }
        if let firstError { throw firstError }
        return values
    }
}
