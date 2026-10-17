import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCoordinatorConflictTests {
    @Test func authoritativeServerConflictPersistsUntilMatchingAcceptance() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        var server = try #require(mutation.rating)
        server.comment = "Neuer Serverstand"
        server.updatedAt = fixture.clock.now.addingTimeInterval(20)
        let authoritative = server
        fixture.cloud.handler = { _ in .conflict(serverRating: authoritative) }
        await fixture.coordinator.flushNow()
        await fixture.coordinator.flushNow()

        let pending = fixture.coordinator.pendingEntries(groupId: "group-a").first
        let durable = try fixture.journal.entries(groupId: "group-a").first
        #expect(pending?.block == .conflict)
        #expect(pending?.serverRating == authoritative)
        #expect(durable?.serverRating == authoritative)
        #expect(fixture.cloud.sent.count == 1)
        let published = fixture.state.events.contains {
            if case .completed(let completed, let outcome, let isCurrent) = $0 {
                return completed == mutation && outcome == .conflict(serverRating: authoritative) && isCurrent
            }
            return false
        }
        #expect(published)
        let rejectedRetry = try fixture.coordinator.retryBlocked(key: mutation.key, matchingMutationID: mutation.id)
        #expect(!rejectedRetry)

        let restarted = RatingCloudSyncCoordinator(
            journal: RatingCloudDirtyJournal(rootURL: fixture.rootURL), transport: fixture.cloud,
            timing: fixture.clock, networkIsAvailable: { false }
        )
        try restarted.restore(groupId: "group-a")
        #expect(restarted.pendingEntries(groupId: "group-a").first?.serverRating == authoritative)
        let staleAcceptance = try restarted.acceptServer(key: mutation.key, matchingMutationID: UUID())
        #expect(!staleAcceptance)
        let accepted = try restarted.acceptServer(key: mutation.key, matchingMutationID: mutation.id)
        #expect(accepted)
        #expect(restarted.pendingEntries(groupId: "group-a").isEmpty)
        let durableAfterAcceptance = try fixture.journal.entries(groupId: "group-a")
        #expect(durableAfterAcceptance.isEmpty)
    }

    @Test func acceptingObsoleteConflictCannotRemoveNewLocalIntention() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let old = try fixture.enqueue()
        let authoritative = try #require(old.rating)
        fixture.cloud.handler = { _ in .conflict(serverRating: authoritative) }
        await fixture.coordinator.flushNow()
        let new = try fixture.enqueue(movieId: old.key.movieId, reviewerId: old.key.reviewerId, comment: "Bewusste neue Fassung")

        let accepted = try fixture.coordinator.acceptServer(key: old.key, matchingMutationID: old.id)

        let retained = fixture.coordinator.pendingEntries(groupId: "group-a").map(\.mutation)
        let durable = try fixture.journal.entries(groupId: "group-a").map(\.mutation)
        #expect(!accepted)
        #expect(retained == [new])
        #expect(durable == [new])
    }

    @Test func failedConflictAcknowledgementLeavesBothMemoryAndDiskIntact() async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        let server = try #require(mutation.rating)
        fixture.cloud.handler = { _ in .conflict(serverRating: server) }
        await fixture.coordinator.flushNow()
        fixture.journal.failAcknowledgements = true

        #expect(throws: RatingCoordinatorTestJournal.Failure.self) {
            try fixture.coordinator.acceptServer(key: mutation.key, matchingMutationID: mutation.id)
        }

        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").first?.block == .conflict)
        let durable = try fixture.journal.entries(groupId: "group-a")
        #expect(durable.first?.mutation == mutation)
        #expect(durable.first?.serverRating == server)
    }
}
