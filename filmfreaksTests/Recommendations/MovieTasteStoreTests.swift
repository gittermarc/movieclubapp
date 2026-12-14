import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieTasteStoreTests {
    @Test func pendingSaveAndDeleteAreVisibleWithoutARefresh() async throws {
        let fixture = try isolatedFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = members(fixture, movies: movies)
        let context = movies.ratingWriteContext
        let activation = users.groupActivationID
        let id = fixture.movie.id
        let saved = await movies.upsertRating(for: id, rating: fixture.rating("Offline"), context: context)
        try #require(saved == .savedPendingSync)
        let captured = try #require(MovieTasteSource.capture(
            movies: movies, users: users, expected: context, memberActivationID: activation))

        let deleted = await movies.deleteRating(for: id, reviewerId: fixture.reviewerID, context: context)
        try #require(deleted == .savedPendingSync)
        let current = try #require(MovieTasteSource.capture(
            movies: movies, users: users, expected: context, memberActivationID: activation))

        // The earlier value must remain usable even after the store has changed.
        let before = MovieTasteCalculator.calculate(captured.input(), for: .club)
        let profile = try #require(before.profiles[fixture.reviewerID])
        #expect(profile.numericFilmCount == 1)
        #expect(profile.meanScore == 10)
        #expect(profile.films[id]?.contribution.value == 10)
        let after = MovieTasteCalculator.calculate(current.input(), for: .club)
        let empty = try #require(after.profiles[fixture.reviewerID])
        #expect(empty.numericFilmCount == 0)
        #expect(empty.meanScore == nil)
        #expect(empty.films.isEmpty)
        let pending = try fixture.pending(movies, groupId: context.groupId)
        #expect(pending.map(\.mutation.operation) == [.delete])
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func staleActivationsAndUnreadableOrRepairingCachesDenyCapture() throws {
        let fixture = try isolatedFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = members(fixture, movies: movies)
        let original = movies.ratingWriteContext
        let initialMembers = users.groupActivationID
        movies.activateGroup(id: "other", name: nil, refresh: false)
        movies.activateGroup(id: original.groupId, name: nil, refresh: false)
        let current = movies.ratingWriteContext
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: initialMembers) == nil)
        users.activate(context: current)
        let activation = users.groupActivationID
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: original, memberActivationID: activation) == nil)
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: initialMembers) == nil)
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: activation) != nil)
        movies.isRepairingMovieCache = true
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: activation) == nil)
        movies.isRepairingMovieCache = false
        let key = movies.groupKey(current.groupId)
        movies.ratingRestoreErrors[key] = "Journal nicht wiederhergestellt"
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: activation) == nil)
        movies.ratingRestoreErrors.removeValue(forKey: key)
        movies.cacheLoadErrors[key] = "Unlesbar"
        #expect(MovieTasteSource.capture(movies: movies, users: users,
            expected: current, memberActivationID: activation) == nil)
    }

    private func isolatedFixture() throws -> MovieRatingIntegrationFixture {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        return try MovieRatingIntegrationFixture(groupId: "taste-club")
    }

    private func members(_ fixture: MovieRatingIntegrationFixture, movies: MovieStore) -> UserStore {
        let users = UserStore(useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.activate(context: movies.ratingWriteContext)
        users.users = [User(id: fixture.reviewerID, name: "Marc")]
        return users
    }
}
