import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingStatusIntegrationTests {
    private enum PermanentFailure: Error { case denied }

    @Test func movieAndRatingPendingCountsAreCombinedExactlyOnce() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        store.applyPendingCount(2, forGroupId: nil)
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Ein Ratingauftrag"))
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Derselbe Schlüssel"))

        #expect(store.pendingRatingChangesCount == 1)
        #expect(store.pendingCloudChangesCount == 3)
        fixture.network.online = true
        try await fixture.flush(store)

        #expect(store.pendingRatingChangesCount == 0)
        #expect(store.pendingCloudChangesCount == 2)
    }

    @Test func successfulMovieFetchDoesNotClearAPermanentRatingErrorOrRetryIt() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Noch ausstehend"))
        fixture.cloud.handler = { _ in throw PermanentFailure.denied }
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        await coordinator.flushNow()
        let originalError = try #require(store.lastRatingSyncError)

        await store.loadFromCloud()
        await coordinator.flushNow()

        #expect(store.lastRatingSyncError == originalError)
        #expect(store.lastCloudSyncError != nil)
        #expect(store.pendingRatingChangesCount == 1)
        #expect(fixture.cloud.sent.count == 1)
        #expect(fixture.comment(in: store) == "Noch ausstehend")
    }

    @Test func missingGroupContextIsRetainedAndLaterRecoveryUsesTheSameIdentityAndTimestamp() async throws {
        let groupId = UUID().uuidString
        let fixture = try MovieRatingIntegrationFixture(groupId: groupId)
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Wartet auf Kontext"))
        let original = try fixture.mutation(store, groupId: groupId)
        fixture.cloud.handler = { _ in throw CloudKitRoutingError.groupContextNotReady(groupId: groupId) }
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        await coordinator.flushNow()
        let blocked = try fixture.pending(store, groupId: groupId)
        #expect(blocked.first?.block == .waitingForGroupContext)
        #expect(store.pendingRatingChangesCount == 1)

        fixture.cloud.handler = nil
        store.handleGroupContextUpsert(groupId: groupId)
        await coordinator.flushNow()

        #expect(fixture.cloud.sent.count == 2)
        #expect(fixture.cloud.sent.allSatisfy { $0.id == original.id && $0.key == original.key })
        let timestamps = fixture.cloud.sent.compactMap { $0.rating?.updatedAt }
        let expectedTimestamps = [original.rating?.updatedAt, original.rating?.updatedAt].compactMap { $0 }
        #expect(timestamps == expectedTimestamps)
        #expect(store.pendingRatingChangesCount == 0)
        #expect(store.lastRatingSyncError == nil)
    }

    @Test func newerAuthoritativeServerRatingIsCheckpointedBeforeJournalRemoval() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Lokale Absicht"))
        let pending = try fixture.mutation(store)
        var server = try #require(pending.rating)
        server.comment = "Neuerer Serverstand"
        server.updatedAt = fixture.clock.now.addingTimeInterval(30)
        let authoritative = server
        fixture.cloud.handler = { _ in .conflict(serverRating: authoritative) }
        fixture.network.online = true

        try await fixture.flush(store)

        #expect(fixture.comment(in: store) == "Neuerer Serverstand")
        #expect(store.pendingRatingChangesCount == 0)
        let durable = try fixture.journal.entries(groupId: nil)
        #expect(durable.isEmpty)
        fixture.network.online = false
        #expect(fixture.comment(in: fixture.makeStore()) == "Neuerer Serverstand")
    }

    @Test func ambiguousConflictRetainsLocalIntentUntilExplicitServerAcceptance() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Lokaler Entwurf"))
        let mutation = try fixture.mutation(store)
        var server = try #require(mutation.rating)
        server.comment = "Gleichzeitige Serveränderung"
        let ambiguous = server
        fixture.cloud.handler = { _ in .conflict(serverRating: ambiguous) }
        fixture.network.online = true
        try await fixture.flush(store)

        #expect(fixture.comment(in: store) == "Lokaler Entwurf")
        #expect(store.pendingRatingChangesCount == 1)
        #expect(store.lastRatingSyncError != nil)
        let accepted = try store.acceptServerRating(key: mutation.key, matchingMutationID: mutation.id)

        #expect(accepted)
        #expect(fixture.comment(in: store) == "Gleichzeitige Serveränderung")
        #expect(store.pendingRatingChangesCount == 0)
        #expect(store.lastRatingSyncError == nil)
    }
}
