import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCoordinatorPersistenceTests {
    @Test func restartRestoresFullUpsertsAndDeletesAcrossGroups() throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let upsert = try fixture.enqueue(comment: "Dauerhaft, auch ohne Netz")
        let deletion = try fixture.coordinator.queueDelete(movieId: UUID(), groupId: "group-a", reviewerId: UUID())
        let local = try fixture.enqueue(groupId: nil)
        let other = try fixture.enqueue(groupId: "group-b")
        fixture.coordinator.cancelScheduledFlush()
        let restarted = RatingCloudSyncCoordinator(
            journal: RatingCloudDirtyJournal(rootURL: fixture.rootURL), transport: fixture.cloud,
            timing: fixture.clock, networkIsAvailable: { false }
        )
        try restarted.restore(groupId: "group-a")
        try restarted.restore(groupId: "group-b")
        try restarted.restore(groupId: nil)

        let restored = restarted.pendingEntries(groupId: "group-a").map(\.mutation)
        let restoredLocal = restarted.pendingEntries(groupId: nil).map(\.mutation)
        let restoredOther = restarted.pendingEntries(groupId: "group-b").map(\.mutation)
        #expect(Set(restored.map(\.id)) == [upsert.id, deletion.id])
        #expect(restored.contains(upsert))
        #expect(restored.contains(deletion))
        #expect(restoredLocal == [local])
        #expect(restoredOther == [other])
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func durablePayloadAndAttemptExistBeforeTransportStarts() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        var observed: [RatingJournalEntry] = []
        fixture.cloud.handler = { mutation in
            observed = try fixture.journal.entries(groupId: mutation.key.groupId)
            return .applied(serverRating: mutation.rating)
        }
        let mutation = try fixture.enqueue()

        await fixture.coordinator.flushNow()

        #expect(observed.count == 1)
        #expect(observed.first?.mutation == mutation)
        #expect(observed.first?.attempts == 1)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
        let stored = try fixture.journal.entries(groupId: "group-a")
        #expect(stored.isEmpty)
    }

    @Test func failedDurableEnqueueDoesNotChangeMemoryOrSendAnything() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.journal.failWrites = true

        #expect(throws: RatingCoordinatorTestJournal.Failure.self) { try fixture.enqueue() }
        await fixture.coordinator.flushNow()

        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
        #expect(fixture.cloud.sent.isEmpty)
        let stored = try fixture.journal.entries(groupId: "group-a")
        #expect(stored.isEmpty)
        #expect(fixture.state.events.count == 1)
    }

    @Test func failurePersistingAttemptBlocksUploadAndKeepsDurableIntention() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        fixture.journal.failWrites = true

        await fixture.coordinator.flushNow()
        await fixture.coordinator.flushNow()

        let pending = fixture.coordinator.pendingEntries(groupId: "group-a")
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(pending.first?.mutation == mutation)
        #expect(pending.first?.block == .journalFailure)
        #expect(durable.first?.mutation == mutation)
        #expect(durable.first?.attempts == 0)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func failedAcknowledgementRetainsMutationForRecovery() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        fixture.journal.failAcknowledgements = true

        await fixture.coordinator.flushNow()
        await fixture.coordinator.flushNow()

        let pending = fixture.coordinator.pendingEntries(groupId: "group-a")
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(pending.first?.mutation == mutation)
        #expect(pending.first?.block == .journalFailure)
        #expect(durable.first?.mutation == mutation)
        #expect(fixture.cloud.sent.count == 1)
        fixture.journal.failAcknowledgements = false
        let resumed = try fixture.coordinator.retryBlocked(key: mutation.key, matchingMutationID: mutation.id)
        #expect(resumed)
        await fixture.coordinator.flushNow()
        #expect(fixture.cloud.sent.count == 2)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
    }

    @Test func corruptJournalIsReportedAndNeverOverwrittenByEnqueue() throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let url = fixture.journal.base.journalURL(groupId: "group-a")
        let damaged = Data("{broken-rating-journal".utf8)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try damaged.write(to: url)

        #expect(throws: (any Error).self) { try fixture.coordinator.restore(groupId: "group-a") }
        #expect(throws: (any Error).self) { try fixture.enqueue() }

        let retained = try Data(contentsOf: url)
        #expect(retained == damaged)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
        #expect(fixture.cloud.sent.isEmpty)
    }
}
