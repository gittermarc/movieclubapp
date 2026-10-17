import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCheckpointTests {
    @Test func cacheCheckpointRunsBeforeDurableAcknowledgement() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        var checkpointed: [UUID] = []
        var wasStillDurable = false
        let coordinator = makeCoordinator(fixture, checkpoint: { mutation, outcome in
            let durable = try fixture.journal.entries(groupId: mutation.key.groupId)
            wasStillDurable = durable.contains { $0.mutation.id == mutation.id }
            if case .applied = outcome { checkpointed.append(mutation.id) }
        })
        defer { coordinator.cancelScheduledFlush() }
        let mutation = try enqueue(coordinator)

        await coordinator.flushNow()

        #expect(wasStillDurable)
        #expect(checkpointed == [mutation.id])
        #expect(coordinator.pendingEntries(groupId: "group-a").isEmpty)
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(durable.isEmpty)
    }

    @Test func failedCheckpointRetainsJournalAndDoesNotPublishSuccess() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let coordinator = makeCoordinator(fixture, checkpoint: { _, _ in
            throw RatingCoordinatorTestJournal.Failure.write
        })
        defer { coordinator.cancelScheduledFlush() }
        let mutation = try enqueue(coordinator)

        await coordinator.flushNow()
        await coordinator.flushNow()

        let pending = coordinator.pendingEntries(groupId: "group-a")
        let durable = try fixture.journal.entries(groupId: "group-a")
        let success = fixture.state.events.contains {
            if case .completed(_, _, true) = $0 { return true }
            return false
        }
        #expect(pending.first?.mutation == mutation)
        #expect(pending.first?.block == .journalFailure)
        #expect(durable.first?.mutation == mutation)
        #expect(fixture.cloud.sent.count == 1)
        #expect(!success)
    }

    @Test func obsoleteUploadNeverCheckpointsNewerLocalIntent() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.hold = true
        var checkpointed: [UUID] = []
        let coordinator = makeCoordinator(fixture, checkpoint: { mutation, _ in checkpointed.append(mutation.id) })
        defer { coordinator.cancelScheduledFlush() }
        let old = try enqueue(coordinator)
        let flush = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }
        let new = try coordinator.queueDelete(movieId: old.key.movieId, groupId: "group-a", reviewerId: old.key.reviewerId)
        fixture.cloud.finish(old, with: .success(.applied(serverRating: old.rating)))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }
        fixture.cloud.finish(new, with: .success(.deleted))
        await flush.value

        #expect(checkpointed == [new.id])
        #expect(coordinator.pendingEntries(groupId: "group-a").isEmpty)
    }

    @Test func conflictAcceptanceCheckpointsAuthoritativeServerBeforeRemoval() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        var outcomes: [RatingCloudOutcome] = []
        let coordinator = makeCoordinator(fixture, checkpoint: { _, outcome in outcomes.append(outcome) })
        defer { coordinator.cancelScheduledFlush() }
        let mutation = try enqueue(coordinator)
        var server = try #require(mutation.rating)
        server.comment = "Maßgeblicher Serverstand"
        let authoritative = server
        fixture.cloud.handler = { _ in .conflict(serverRating: authoritative) }
        await coordinator.flushNow()
        #expect(outcomes.isEmpty)

        let accepted = try coordinator.acceptServer(key: mutation.key, matchingMutationID: mutation.id)

        #expect(accepted)
        #expect(outcomes == [.conflict(serverRating: authoritative)])
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(durable.isEmpty)
    }

    @Test func failedConflictCheckpointKeepsAuthoritativePayloadRecoverable() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let coordinator = makeCoordinator(fixture, checkpoint: { _, _ in throw RatingCoordinatorTestJournal.Failure.write })
        defer { coordinator.cancelScheduledFlush() }
        let mutation = try enqueue(coordinator)
        let authoritative = try #require(mutation.rating)
        fixture.cloud.handler = { _ in .conflict(serverRating: authoritative) }
        await coordinator.flushNow()

        #expect(throws: RatingCoordinatorTestJournal.Failure.self) {
            try coordinator.acceptServer(key: mutation.key, matchingMutationID: mutation.id)
        }

        let pending = coordinator.pendingEntries(groupId: "group-a")
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(pending.first?.block == .journalFailure)
        #expect(durable.first?.block == .conflict)
        #expect(durable.first?.serverRating == authoritative)
    }

    @Test func discardIsGenerationCheckedAndDoesNotSendImplicitCloudDeletion() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let old = try fixture.enqueue()
        let new = try fixture.enqueue(movieId: old.key.movieId, reviewerId: old.key.reviewerId)

        let stale = try fixture.coordinator.discard(key: old.key, matchingMutationID: old.id)
        let discarded = try fixture.coordinator.discard(key: new.key, matchingMutationID: new.id)
        await fixture.coordinator.flushNow()

        #expect(!stale)
        #expect(discarded)
        #expect(fixture.cloud.sent.isEmpty)
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(durable.isEmpty)
    }

    @Test func failedDiscardPreservesQueueAndJournal() throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        fixture.journal.failAcknowledgements = true

        #expect(throws: RatingCoordinatorTestJournal.Failure.self) {
            try fixture.coordinator.discard(key: mutation.key, matchingMutationID: mutation.id)
        }

        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").first?.mutation == mutation)
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(durable.first?.mutation == mutation)
    }

    @Test func overlappingFlushesPublishOneBalancedActivityPair() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.hold = true
        var activity: [Bool] = []
        let coordinator = makeCoordinator(fixture, activity: { activity.append($0) })
        defer { coordinator.cancelScheduledFlush() }
        let mutation = try enqueue(coordinator)
        let flush = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }

        await coordinator.flushNow()
        fixture.cloud.finish(mutation, with: .success(.applied(serverRating: mutation.rating)))
        await flush.value

        #expect(activity == [true, false])
    }

    private func makeCoordinator(
        _ fixture: RatingCoordinatorTestFixture,
        checkpoint: ((RatingCloudMutation, RatingCloudOutcome) throws -> Void)? = nil,
        activity: ((Bool) -> Void)? = nil
    ) -> RatingCloudSyncCoordinator {
        RatingCloudSyncCoordinator(
            journal: fixture.journal, transport: fixture.cloud, timing: fixture.clock,
            debounce: 600, networkIsAvailable: { fixture.state.online },
            onEvent: { fixture.state.events.append($0) },
            beforeAcknowledgement: checkpoint, onActivity: activity
        )
    }

    private func enqueue(_ coordinator: RatingCloudSyncCoordinator) throws -> RatingCloudMutation {
        try coordinator.queueUpsert(
            rating: Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [:], comment: "Dauerhaft"),
            movieId: UUID(), groupId: "group-a"
        )
    }
}
