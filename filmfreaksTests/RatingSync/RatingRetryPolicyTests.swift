import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingRetryPolicyTests {
    @Test func transientCloudFailuresUseBoundedExponentialBackoff() {
        let policy = RatingRetryPolicy(maximumAttempts: 6, baseDelay: 2, maximumDelay: 5)

        #expect(policy.decision(for: CKError(.networkFailure), attempts: 1) == .retry(after: 2))
        #expect(policy.decision(for: CKError(.networkUnavailable), attempts: 2) == .retry(after: 4))
        #expect(policy.decision(for: CKError(.serviceUnavailable), attempts: 3) == .retry(after: 5))
        #expect(policy.decision(for: CKError(.zoneBusy), attempts: 5) == .retry(after: 5))
    }

    @Test func rateLimitRespectsServerMinimumBeyondLocalMaximum() {
        let policy = RatingRetryPolicy(baseDelay: 1, maximumDelay: 30)
        let error = CKError(.requestRateLimited, userInfo: [CKErrorRetryAfterKey: 600.0])

        #expect(policy.decision(for: error, attempts: 1) == .retry(after: 600))
    }

    @Test func shortOrInvalidServerHintDoesNotDefeatLocalBackoff() {
        let policy = RatingRetryPolicy(baseDelay: 2)
        let short = CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: 0.5])
        let negative = CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: -10.0])
        let notFinite = CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: Double.infinity])

        #expect(policy.decision(for: short, attempts: 2) == .retry(after: 4))
        #expect(policy.decision(for: negative, attempts: 2) == .retry(after: 4))
        #expect(policy.decision(for: notFinite, attempts: 2) == .retry(after: 4))
    }

    @Test func maximumAttemptsStopsAutomaticRetry() {
        let policy = RatingRetryPolicy(maximumAttempts: 3)

        #expect(policy.decision(for: CKError(.networkFailure), attempts: 3) == .blocked(.retryLimit))
        #expect(policy.decision(for: CKError(.networkFailure), attempts: 99) == .blocked(.retryLimit))
    }

    @Test func lostResponseAndTemporaryAccountOutageRemainRetryable() {
        let policy = RatingRetryPolicy()

        #expect(policy.decision(for: CKError(.serverResponseLost), attempts: 1) == .retry(after: 1))
        #expect(policy.decision(for: CKError(.accountTemporarilyUnavailable), attempts: 1) == .retry(after: 1))
    }

    @Test func missingGroupContextNeedsExplicitResumeInsteadOfTimerLoop() {
        let policy = RatingRetryPolicy()
        let error = CloudKitRoutingError.groupContextNotReady(groupId: UUID().uuidString)

        #expect(policy.decision(for: error, attempts: 1) == .blocked(.waitingForGroupContext))
        #expect(policy.decision(for: error, attempts: 99) == .blocked(.waitingForGroupContext))
    }

    @Test func permissionAuthenticationAndConfigurationFailuresStayBlocked() {
        let policy = RatingRetryPolicy()

        #expect(policy.decision(for: CKError(.permissionFailure), attempts: 1) == .blocked(.permanentFailure))
        #expect(policy.decision(for: CKError(.notAuthenticated), attempts: 1) == .blocked(.permanentFailure))
        #expect(policy.decision(for: CKError(.badContainer), attempts: 1) == .blocked(.permanentFailure))
        #expect(policy.decision(for: CKError(.quotaExceeded), attempts: 1) == .blocked(.permanentFailure))
    }

    @Test func conflictRequiresResolutionAndPartialFailuresCannotBecomeBatchSuccess() {
        let policy = RatingRetryPolicy()

        #expect(policy.decision(for: CKError(.serverRecordChanged), attempts: 1) == .blocked(.conflict))
        #expect(policy.decision(for: CKError(.partialFailure), attempts: 1) == .blocked(.permanentFailure))
    }

    @Test func unknownFailuresAreNotRetriedBlindly() {
        let policy = RatingRetryPolicy()
        let error = NSError(domain: "RatingRetryPolicyTests", code: 42)

        #expect(policy.decision(for: error, attempts: 1) == .blocked(.permanentFailure))
        #expect(policy.decision(for: URLError(.badURL), attempts: 1) == .blocked(.permanentFailure))
    }

    @Test func temporaryURLFailuresFollowTheSameAttemptBudget() {
        let policy = RatingRetryPolicy(maximumAttempts: 2)

        #expect(policy.decision(for: URLError(.notConnectedToInternet), attempts: 1) == .retry(after: 1))
        #expect(policy.decision(for: URLError(.timedOut), attempts: 2) == .blocked(.retryLimit))
    }

    @Test func cancellationRemainsDurableAndUsesControlledBudgetIfResumed() {
        let policy = RatingRetryPolicy(maximumAttempts: 2)

        #expect(policy.decision(for: CancellationError(), attempts: 1) == .retry(after: 1))
        #expect(policy.decision(for: CancellationError(), attempts: 2) == .blocked(.retryLimit))
    }

    @Test func malformedConfigurationAndAttemptCountsStayFinite() {
        let policy = RatingRetryPolicy(maximumAttempts: 0, baseDelay: .nan, maximumDelay: .infinity)
        let negativeAttempts = policy.decision(for: CKError(.networkFailure), attempts: Int.min)

        #expect(policy.maximumAttempts == 1)
        #expect(negativeAttempts == .retry(after: 1))
        #expect(policy.decision(for: CKError(.networkFailure), attempts: Int.max) == .blocked(.retryLimit))
    }
}
