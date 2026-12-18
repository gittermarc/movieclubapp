#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoreTests {
    @Test(arguments: [false, true])
    func onlyAcceptedLocalWritesChangeContributions(pendingSync: Bool) async throws {
        let rig = try YearInReviewStoreSetup(pendingSync: pendingSync)
        let fixture = rig.fixture
        defer { fixture.cleanup() }
        let movies = rig.movies
        let id = fixture.movie.id
        let member = fixture.reviewerID
        let context = movies.ratingWriteContext
        let accepted: MovieRatingSaveResult = pendingSync ? .savedPendingSync : .saved
        let initial = try #require(rig.capture())
        let saved = await movies.upsertRating(for: id, rating: fixture.rating("Offline"), context: context)
        try #require(saved == accepted)
        let submitted = try #require(rig.capture())
        #expect(submitted.libraryRevision == movies.libraryRevision)
        #expect(!initial.isCurrent(movies: movies, users: rig.users))

        // Fail the durable step in each mode. Neither failure publishes a deletion.
        fixture.fileAccess.failWrites = !pendingSync
        fixture.journal.failWrites = pendingSync
        let rejected = await movies.deleteRating(for: id, reviewerId: member, context: context)
        fixture.fileAccess.failWrites = false
        fixture.journal.failWrites = false
        guard case .localFailure = rejected else {
            Issue.record("The injected persistence failure must reject the deletion.")
            return
        }
        let retained = try #require(rig.capture())
        #expect(submitted.isCurrent(movies: movies, users: rig.users))
        #expect(retained.index(calendar: rig.calendar).films[id]?.contributions[member]?.value == 10)

        let deleted = await movies.deleteRating(for: id, reviewerId: member, context: context)
        try #require(deleted == accepted)
        let current = try #require(rig.capture())
        #expect(!submitted.isCurrent(movies: movies, users: rig.users))
        // Project all three captures after deletion to check their independence.
        let before = try #require(initial.index(calendar: rig.calendar).films[id])
        let offline = try #require(submitted.index(calendar: rig.calendar).films[id])
        let after = try #require(current.index(calendar: rig.calendar).films[id])
        #expect(before.contributions.isEmpty)
        let row = try #require(offline.contributions[member])
        #expect(row.value == 10)
        #expect(row.source == .criteria)
        #expect(row.ownership == .reviewerID)
        #expect(after.contributions.isEmpty)
        #expect(after.watchedDate == nil)
        if pendingSync {
            let pending = try fixture.pending(movies, groupId: context.groupId)
            #expect(pending.map(\.mutation.operation) == [.delete])
        }
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func returningToTheSameGroupNeedsBothNewActivations() throws {
        let rig = try YearInReviewStoreSetup()
        defer { rig.fixture.cleanup() }
        let movies = rig.movies
        let users = rig.users
        let first = try #require(rig.capture())
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        #expect(rig.capture() == nil)
        users.activate(context: movies.ratingWriteContext)
        let empty = try #require(rig.capture())
        #expect(empty.index(calendar: rig.calendar).films.isEmpty)

        movies.activateGroup(id: first.scope.context.groupId, name: nil, refresh: false)
        #expect(rig.capture() == nil)
        users.activate(context: movies.ratingWriteContext)
        #expect(!first.isCurrent(movies: movies, users: users))
        #expect(YearInReviewSource.capture(movies: movies, users: users,
            expected: first.scope.context, memberActivationID: users.groupActivationID) == nil)
        #expect(YearInReviewSource.capture(movies: movies, users: users,
            expected: movies.ratingWriteContext, memberActivationID: first.scope.memberActivationID) == nil)
        let returned = try #require(rig.capture())
        #expect(returned.index(calendar: rig.calendar).films[rig.fixture.movie.id] != nil)
        users.currentGroupId = "review-b"
        #expect(rig.capture() == nil)
    }

    @Test func repairAndErrorsInTheActiveGroupBlockReadingAndReuse() throws {
        let rig = try YearInReviewStoreSetup()
        defer { rig.fixture.cleanup() }
        let movies = rig.movies
        let active = movies.groupKey(movies.currentGroupId)
        let foreign = movies.groupKey("review-b")
        movies.cacheLoadErrors[foreign] = "Unlesbar"
        movies.ratingRestoreErrors[foreign] = "Wiederherstellung fehlgeschlagen"
        let source = try #require(rig.capture())
        movies.isRepairingMovieCache = true
        #expect(rig.capture() == nil)
        #expect(!source.isCurrent(movies: movies, users: rig.users))
        movies.isRepairingMovieCache = false
        movies.ratingRestoreErrors[active] = "Wiederherstellung fehlgeschlagen"
        #expect(rig.capture() == nil)
        #expect(!source.isCurrent(movies: movies, users: rig.users))
        movies.ratingRestoreErrors.removeValue(forKey: active)
        movies.cacheLoadErrors[active] = "Unlesbar"
        #expect(rig.capture() == nil)
        #expect(!source.isCurrent(movies: movies, users: rig.users))
    }

    @Test func captureUsesThePublishedListUntilTheStoreDetectsACorruptCache() throws {
        let rig = try YearInReviewStoreSetup()
        defer { rig.fixture.cleanup() }
        let group = rig.movies.currentGroupId
        let persistence = rig.fixture.persistence
        persistence.flushPendingWritesForTesting()
        let url = persistence.fileURLForTesting(kind: .watchedMovies, groupId: group)
        let damaged = Data([0xFF])
        try damaged.write(to: url)
        let published = try #require(rig.capture())
        #expect(published.index(calendar: rig.calendar).films[rig.fixture.movie.id] != nil)

        rig.movies.activateGroup(id: group, name: nil, refresh: false)
        rig.users.activate(context: rig.movies.ratingWriteContext)
        #expect(rig.movies.movies.isEmpty)
        #expect(rig.movies.cacheLoadErrors[rig.movies.groupKey(group)] != nil)
        #expect(rig.capture() == nil)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == damaged)
    }

    @Test func rosterAndBacklogChangesInvalidateResultsWithoutGroupSwitch() throws {
        let rig = try YearInReviewStoreSetup()
        defer { rig.fixture.cleanup() }
        let original = try #require(rig.capture())
        rig.users.users = [User(id: rig.fixture.reviewerID, name: "Alex")]
        #expect(!original.isCurrent(movies: rig.movies, users: rig.users))
        let renamed = try #require(rig.capture())
        #expect(renamed.scope == original.scope)
        #expect(renamed.libraryRevision == original.libraryRevision)
        rig.movies.backlogMovies = [rig.fixture.movie]
        #expect(!renamed.isCurrent(movies: rig.movies, users: rig.users))
        let overlap = try #require(rig.capture())
        #expect(overlap.libraryRevision != renamed.libraryRevision)
        #expect(overlap.index(calendar: rig.calendar).films.isEmpty)
    }
}
#endif
