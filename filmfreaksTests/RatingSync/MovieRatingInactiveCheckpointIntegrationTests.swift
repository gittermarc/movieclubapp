import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingInactiveCheckpointIntegrationTests {
    @Test func uploadAcknowledgementAfterGroupSwitchPreservesQueuedMetadata() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "source-group")
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Wird bestätigt"))
        #expect(result == .savedPendingSync)
        var latest = try #require(store.movies.first)
        latest.title = "Titeländerung vor dem Gruppenwechsel"
        store.movies = [latest]
        store.activateLocalGroup()
        fixture.network.online = true

        try await fixture.flush(store)
        fixture.persistence.flushPendingWritesForTesting()

        let restored = try fixture.persistence.loadMoviesStrict(groupId: "source-group")
        let durable = try fixture.journal.entries(groupId: "source-group")
        #expect(restored.first?.title == latest.title)
        #expect(restored.first?.ratings.first?.comment == "Wird bestätigt")
        #expect(store.movies.isEmpty)
        #expect(store.currentGroupId == nil)
        #expect(durable.isEmpty)
    }
}
