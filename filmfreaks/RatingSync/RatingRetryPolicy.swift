import CloudKit
import Foundation

nonisolated enum RatingRetryDecision: Equatable, Sendable {
    case retry(after: TimeInterval)
    case blocked(RatingMutationBlock)
}

/// A bounded retry policy. Permission, configuration and unknown failures require intervention.
/// `attempts` includes the current, durably recorded send attempt.
@MainActor
struct RatingRetryPolicy {
    let maximumAttempts: Int
    private let baseDelay: TimeInterval
    private let maximumDelay: TimeInterval

    init(
        maximumAttempts: Int = 5,
        baseDelay: TimeInterval = 1,
        maximumDelay: TimeInterval = 300
    ) {
        self.maximumAttempts = max(1, maximumAttempts)
        self.baseDelay = baseDelay.isFinite ? max(0.05, baseDelay) : 1
        self.maximumDelay = maximumDelay.isFinite ? max(0.05, maximumDelay) : 300
    }

    func decision(for error: Error, attempts: Int) -> RatingRetryDecision {
        if error is CloudKitRoutingError {
            return .blocked(.waitingForGroupContext)
        }

        if let cloudError = error as? CKError {
            if cloudError.code == .serverRecordChanged {
                return .blocked(.conflict)
            }
            guard isTransient(cloudError.code) else { return .blocked(.permanentFailure) }
            return retryDecision(attempts: attempts, serverDelay: retryAfter(cloudError))
        }

        if error is CancellationError {
            // The coordinator cancels scheduling when its task is cancelled; the entry stays durable.
            return retryDecision(attempts: attempts, serverDelay: nil)
        }

        if let urlError = error as? URLError, isTransient(urlError.code) {
            return retryDecision(attempts: attempts, serverDelay: nil)
        }

        return .blocked(.permanentFailure)
    }

    private func retryDecision(attempts: Int, serverDelay: TimeInterval?) -> RatingRetryDecision {
        guard attempts < maximumAttempts else { return .blocked(.retryLimit) }
        let exponent = attempts > 1 ? min(62, attempts - 1) : 0
        let exponentialDelay = baseDelay * pow(2, Double(exponent))
        let localDelay = min(maximumDelay, exponentialDelay)
        // CloudKit's retry hint is a minimum, so it may exceed our local backoff ceiling.
        return .retry(after: max(localDelay, serverDelay ?? 0))
    }

    private func retryAfter(_ error: CKError) -> TimeInterval? {
        guard let number = error.userInfo[CKErrorRetryAfterKey] as? NSNumber else { return nil }
        let seconds = number.doubleValue
        return seconds.isFinite && seconds > 0 ? seconds : nil
    }

    private func isTransient(_ code: CKError.Code) -> Bool {
        switch code {
        case .networkFailure, .networkUnavailable, .serviceUnavailable, .requestRateLimited,
             .zoneBusy, .serverResponseLost, .accountTemporarilyUnavailable, .operationCancelled:
            return true
        default:
            // Includes partialFailure: callers must inspect each record, never acknowledge a batch.
            return false
        }
    }

    private func isTransient(_ code: URLError.Code) -> Bool {
        switch code {
        case .timedOut, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost,
             .dnsLookupFailed, .notConnectedToInternet, .internationalRoamingOff,
             .callIsActive, .dataNotAllowed, .resourceUnavailable:
            return true
        default:
            return false
        }
    }
}
