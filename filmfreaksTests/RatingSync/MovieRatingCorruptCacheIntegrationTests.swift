import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingCorruptCacheIntegrationTests {
    @Test func corruptActiveCacheCannotBeReplacedByEmptyAcknowledgement() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let original = fixture.makeStore()
        let result = await original.upsertRating(for: fixture.movie.id, rating: fixture.rating("Dauerhafte Absicht"))
        #expect(result == .savedPendingSync)
        original.ratingSyncCoordinator?.cancelScheduledFlush()
        fixture.persistence.flushPendingWritesForTesting()
        let url = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: nil)
        let damaged = Data("{unlesbarer-cache".utf8)
        try damaged.write(to: url)
        let restarted = fixture.makeStore()
        fixture.network.online = true

        try await fixture.flush(restarted)

        let durable = try fixture.journal.entries(groupId: nil)
        let unchanged = try Data(contentsOf: url)
        #expect(durable.count == 1)
        #expect(restarted.pendingRatingChangesCount == 1)
        #expect(restarted.lastRatingSyncError != nil)
        #expect(unchanged == damaged)
    }

    @Test func corruptInactiveGroupCacheKeepsItsJournalAndDoesNotTouchVisibleGroup() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "source-group")
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Andere Gruppe"))
        #expect(result == .savedPendingSync)
        store.activateLocalGroup()
        fixture.persistence.flushPendingWritesForTesting()
        let url = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: "source-group")
        let damaged = Data("{unlesbarer-inaktiver-cache".utf8)
        try damaged.write(to: url)
        fixture.network.online = true

        try await fixture.flush(store)

        let durable = try fixture.journal.entries(groupId: "source-group")
        let unchanged = try Data(contentsOf: url)
        #expect(durable.count == 1)
        #expect(store.currentGroupId == nil)
        #expect(store.movies.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
        #expect(unchanged == damaged)
    }
}
