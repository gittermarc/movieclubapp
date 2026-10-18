import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingConcurrencyIntegrationTests {
    @Test func newerEditDuringUploadSurvivesTheOlderAcknowledgement() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Erste Fassung"))
        let first = try fixture.mutation(store)
        fixture.cloud.hold = true
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }

        fixture.clock.advance(by: 1)
        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Neue Fassung"))
        let newer = try fixture.mutation(store)
        #expect(result == .savedPendingSync)
        #expect(first.id != newer.id)
        fixture.cloud.finish(first, with: .success(.applied(serverRating: first.rating)))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }

        #expect(fixture.comment(in: store) == "Neue Fassung")
        #expect(store.pendingRatingChangesCount == 1)
        let durableDuringUpload = try fixture.journal.entries(groupId: nil)
        #expect(durableDuringUpload.first?.mutation.id == newer.id)
        fixture.cloud.finish(newer, with: .success(.applied(serverRating: newer.rating)))
        await upload.value

        #expect(store.pendingRatingChangesCount == 0)
        let cached = try fixture.persistence.loadMoviesStrict(groupId: nil)
        #expect(cached.first?.ratings.first?.comment == "Neue Fassung")
    }

    @Test func deleteDuringUploadCannotBeUndoneByTheOlderUpsertCompletion() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Wird wieder gelöscht"))
        let first = try fixture.mutation(store)
        fixture.cloud.hold = true
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }

        let result = await store.deleteRating(for: fixture.movie.id, reviewerId: fixture.reviewerID)
        let deletion = try fixture.mutation(store)
        #expect(result == .savedPendingSync)
        fixture.cloud.finish(first, with: .success(.applied(serverRating: first.rating)))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }

        let ratingsBeforeDeleteAcknowledgement = try #require(store.movies.first).ratings
        #expect(ratingsBeforeDeleteAcknowledgement.isEmpty)
        #expect(store.pendingRatingChangesCount == 1)
        fixture.cloud.finish(deletion, with: .success(.deleted))
        await upload.value

        let confirmedRatings = try #require(store.movies.first).ratings
        #expect(confirmedRatings.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func defaultGroupUploadCompletesIntoItsOriginalCacheAfterSwitchingGroups() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let other = Movie(title: "Heat", year: "1995")
        try fixture.persistence.saveMoviesImmediately([other], groupId: "other-group")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "other-group")
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Standardgruppe"))
        let mutation = try fixture.mutation(store)
        fixture.cloud.hold = true
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }

        store.joinGroup(withInviteCode: "other-group")
        fixture.cloud.finish(mutation, with: .success(.applied(serverRating: mutation.rating)))
        await upload.value

        #expect(store.currentGroupId == "other-group")
        #expect(store.movies.first?.id == other.id)
        let visibleRatings = try #require(store.movies.first).ratings
        #expect(visibleRatings.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
        let defaultCache = try fixture.persistence.loadMoviesStrict(groupId: nil)
        let otherCache = try fixture.persistence.loadMoviesStrict(groupId: "other-group")
        #expect(defaultCache.first?.ratings.first?.comment == "Standardgruppe")
        #expect(otherCache.first?.id == other.id)
        store.activateLocalGroup()
        #expect(fixture.comment(in: store) == "Standardgruppe")
        #expect(fixture.cloud.sent.first?.key.groupId == nil)
    }

    @Test func capturedEditorContextIsRejectedAfterLeavingAndReturningToTheSameGroup() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let oldContext = store.ratingWriteContext
        store.joinGroup(withInviteCode: "other-group")
        store.activateLocalGroup()

        let result = await store.upsertRating(
            for: fixture.movie.id, rating: fixture.rating("Veralteter Editor"), context: oldContext
        )

        #expect(!result.isLocallyAccepted)
        if case .notAllowed = result {} else { Issue.record("A previous activation must not save into the new one.") }
        #expect(store.ratingWriteContext != oldContext)
        #expect(fixture.comment(in: store) == nil)
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func oldRefreshIsDiscardedAfterAGroupSwitchAndReturn() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        fixture.loader.holdMovies = true
        let refresh = Task { await store.loadFromCloud() }
        try await ratingCoordinatorEventually { fixture.loader.requestedGroups.count == 1 }
        store.joinGroup(withInviteCode: "other-group")
        store.activateLocalGroup()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Neue Aktivierung"))

        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        await refresh.value

        #expect(fixture.comment(in: store) == "Neue Aktivierung")
        #expect(store.pendingRatingChangesCount == 1)
        #expect(fixture.loader.invalidatedGroups.isEmpty)
        #expect(fixture.loader.discardedGroups.count == 1)
    }
}
