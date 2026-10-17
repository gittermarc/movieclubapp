import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCoordinatorRetryTests {
    @Test func transientFailurePreservesIdentityAndPayloadUntilRetryDeadline() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.handler = { _ in throw URLError(.notConnectedToInternet) }
        let mutation = try fixture.enqueue()
        await fixture.coordinator.flushNow()
        await fixture.coordinator.flushNow()

        let pending = fixture.coordinator.pendingEntries(groupId: "group-a").first
        #expect(pending?.mutation == mutation)
        #expect(pending?.attempts == 1)
        #expect(pending?.nextAttemptAt == fixture.clock.now.addingTimeInterval(2))
        #expect(fixture.cloud.sent.count == 1)
        fixture.coordinator.cancelScheduledFlush()
        fixture.cloud.handler = nil
        fixture.clock.advance(by: 2)
        await fixture.coordinator.flushNow()

        #expect(fixture.cloud.sent == [mutation, mutation])
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
    }

    @Test func retryStateAndDeadlineSurviveCoordinatorRestart() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.handler = { _ in throw URLError(.timedOut) }
        let mutation = try fixture.enqueue()
        await fixture.coordinator.flushNow()
        fixture.coordinator.cancelScheduledFlush()
        let restarted = RatingCloudSyncCoordinator(
            journal: RatingCloudDirtyJournal(rootURL: fixture.rootURL), transport: fixture.cloud,
            timing: fixture.clock, retryPolicy: RatingRetryPolicy(baseDelay: 2)
        )
        defer { restarted.cancelScheduledFlush() }
        try restarted.restore(groupId: "group-a")
        await restarted.flushNow()

        #expect(fixture.cloud.sent.count == 1)
        let restored = restarted.pendingEntries(groupId: "group-a").first
        #expect(restored?.mutation == mutation)
        #expect(restored?.attempts == 1)
        #expect(restored?.nextAttemptAt == fixture.clock.now.addingTimeInterval(2))
        fixture.cloud.handler = nil
        fixture.clock.advance(by: 2)
        await restarted.flushNow()
        #expect(fixture.cloud.sent == [mutation, mutation])
        #expect(restarted.pendingEntries(groupId: "group-a").isEmpty)
    }

    @Test func retryLimitPersistsAndDoesNotSpinAfterRestart() async throws {
        let fixture = try RatingCoordinatorTestFixture(maximumAttempts: 2)
        defer { fixture.cleanup() }
        fixture.cloud.handler = { _ in throw URLError(.networkConnectionLost) }
        let mutation = try fixture.enqueue()
        await fixture.coordinator.flushNow()
        fixture.coordinator.cancelScheduledFlush()
        fixture.clock.advance(by: 2)
        await fixture.coordinator.flushNow()
        let blocked = fixture.coordinator.pendingEntries(groupId: "group-a").first
        #expect(blocked?.block == .retryLimit)
        #expect(blocked?.attempts == 2)

        let restarted = RatingCloudSyncCoordinator(
            journal: RatingCloudDirtyJournal(rootURL: fixture.rootURL), transport: fixture.cloud, timing: fixture.clock
        )
        defer { restarted.cancelScheduledFlush() }
        try restarted.restore(groupId: "group-a")
        fixture.clock.advance(by: 100_000)
        for _ in 0..<5 { await restarted.flushNow() }

        #expect(fixture.cloud.sent == [mutation, mutation])
        #expect(restarted.pendingEntries(groupId: "group-a").first?.block == .retryLimit)
        #expect(restarted.scheduledDate == nil)
    }

    @Test func permanentFailureDoesNotBlockIndependentEntriesOrScheduleRetry() async throws {
        let fixture = try RatingCoordinatorTestFixture(maximumConcurrentSends: 2)
        defer { fixture.cleanup() }
        let failing = try fixture.enqueue()
        try fixture.enqueue()
        try fixture.enqueue(groupId: "group-b")
        fixture.cloud.handler = { mutation in
            if mutation.id == failing.id { throw CKError(.permissionFailure) }
            return .applied(serverRating: mutation.rating)
        }

        await fixture.coordinator.flushNow()
        fixture.clock.advance(by: 100_000)
        await fixture.coordinator.flushNow()

        let retained = fixture.coordinator.pendingEntries(groupId: "group-a")
        #expect(fixture.cloud.sent.count == 3)
        #expect(retained.count == 1)
        #expect(retained.first?.mutation == failing)
        #expect(retained.first?.block == .permanentFailure)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-b").isEmpty)
        #expect(fixture.coordinator.scheduledDate == nil)
    }

    @Test func missingContextRequiresMatchingManualResume() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue(groupId: UUID().uuidString)
        fixture.cloud.handler = { _ in throw CloudKitRoutingError.groupContextNotReady(groupId: mutation.key.groupId ?? "") }
        await fixture.coordinator.flushNow()
        await fixture.coordinator.flushNow()

        let retained = fixture.coordinator.pendingEntries(groupId: mutation.key.groupId).first
        #expect(retained?.block == .waitingForGroupContext)
        #expect(fixture.cloud.sent.count == 1)
        let staleResume = try fixture.coordinator.retryBlocked(key: mutation.key, matchingMutationID: UUID())
        #expect(!staleResume)
        fixture.cloud.handler = nil
        let resumed = try fixture.coordinator.retryBlocked(key: mutation.key, matchingMutationID: mutation.id)
        #expect(resumed)
        await fixture.coordinator.flushNow()
        #expect(fixture.cloud.sent == [mutation, mutation])
        #expect(fixture.coordinator.pendingEntries(groupId: mutation.key.groupId).isEmpty)
    }
}
