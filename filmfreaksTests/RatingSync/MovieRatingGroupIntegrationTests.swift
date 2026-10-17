import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingGroupIntegrationTests {
    @Test func restartRestoresBothGroupsAndUploadsEachToItsCapturedDestination() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        var groupBMovie = fixture.movie
        groupBMovie.title = "Arrival in Gruppe B"
        try fixture.persistence.saveMoviesImmediately([groupBMovie], groupId: "group-b")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "group-b")
        let original = fixture.makeStore()
        _ = await original.upsertRating(for: fixture.movie.id, rating: fixture.rating("Gruppe A"))
        original.joinGroup(withInviteCode: "group-b")
        var renamed = fixture.rating("Gruppe B")
        renamed.reviewerName = "Marc umbenannt"
        _ = await original.upsertRating(for: fixture.movie.id, rating: renamed)
        original.ratingSyncCoordinator?.cancelScheduledFlush()

        let restarted = fixture.makeStore()
        let pendingA = try fixture.pending(restarted, groupId: "group-a")
        let pendingB = try fixture.pending(restarted, groupId: "group-b")
        #expect(pendingA.count == 1)
        #expect(pendingB.count == 1)
        #expect(restarted.pendingRatingChangesCount == 1)
        #expect(fixture.comment(in: restarted) == "Gruppe B")
        fixture.network.online = true
        try await fixture.flush(restarted)

        #expect(Set(fixture.cloud.sent.compactMap { $0.key.groupId }) == Set(["group-a", "group-b"]))
        #expect(fixture.cloud.sent.count == 2)
        #expect(fixture.cloud.sent.allSatisfy { $0.key.reviewerId == fixture.reviewerID })
        let cacheA = try fixture.persistence.loadMoviesStrict(groupId: "group-a")
        let cacheB = try fixture.persistence.loadMoviesStrict(groupId: "group-b")
        #expect(cacheA.first?.ratings.first?.comment == "Gruppe A")
        #expect(cacheB.first?.ratings.first?.comment == "Gruppe B")
        #expect(cacheB.first?.ratings.first?.reviewerName == "Marc umbenannt")
        #expect(restarted.pendingRatingChangesCount == 0)
    }

    @Test func initialUploadCannotTurnAPendingDeleteBackIntoAnUpsert() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        var legacy = fixture.movie
        legacy.ratings = [fixture.rating("Alte eingebettete Bewertung")]
        try fixture.persistence.saveMoviesImmediately([legacy], groupId: nil)
        let store = fixture.makeStore()
        _ = await store.deleteRating(for: legacy.id, reviewerId: fixture.reviewerID)
        let deletion = try fixture.mutation(store)

        // A migration can still hold the pre-edit embedded payload. Its queue
        // admission must respect the newer tombstone for that reviewer key.
        try store.prepareInitialRatingUpload(watched: [legacy], backlog: [], groupId: nil)

        let remaining = try fixture.pending(store)
        #expect(remaining.count == 1)
        #expect(remaining.first?.mutation.id == deletion.id)
        #expect(remaining.first?.mutation.operation == .delete)
        let restarted = fixture.makeStore()
        let restoredRatings = try #require(restarted.movies.first).ratings
        #expect(restoredRatings.isEmpty)
        fixture.network.online = true
        try await fixture.flush(restarted)
        #expect(fixture.cloud.sent.map(\.operation) == [.delete])
    }
}
