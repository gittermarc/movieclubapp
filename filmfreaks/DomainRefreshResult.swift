import Foundation
import CloudKit

/// A completed read, rather than the return of a busy/throttled Void entry point.
nonisolated enum DomainRefreshResult: Equatable, Sendable {
    case succeeded
    case skipped
    case failed(message: String, retryAfter: TimeInterval?)
    case superseded

    var isSuccessful: Bool {
        self == .succeeded
    }

    @MainActor static func failure(_ error: Error) -> DomainRefreshResult {
        if error is CancellationError { return .superseded }
        let problem = GroupDiscoveryFailure.describing(error)
        if problem.kind == .superseded { return .superseded }
        return .failed(message: problem.message, retryAfter: problem.retryAfter)
    }
}
