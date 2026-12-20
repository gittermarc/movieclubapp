#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportDurabilityTests {
    @Test(arguments: [false, true])
    func onlyAcceptedSavesAndDeletionsChangeThePublishedRows(pendingSync: Bool) async throws {
        let rig = try CollectionExportDurabilitySetup(pendingSync: pendingSync)
        let fixture = rig.fixture
        defer { fixture.cleanup() }
        let movies = rig.movies
        let id = fixture.movie.id
        let context = movies.ratingWriteContext
        let key = movies.groupKey(context.groupId)
        let initial = try rig.capture().get()
        let expected: MovieRatingSaveResult = pendingSync ? .savedPendingSync : .saved
        let row = fixture.rating("Lokal angenommen", updatedAt: fixture.clock.now)
        let saved = await movies.upsertRating(for: id, rating: row, context: context)
        try #require(saved == expected)
        let submitted = try rig.capture().get()
        #expect(!rig.isCurrent(initial))

        // Fail the cache checkpoint in local mode and journal admission offline.
        fixture.fileAccess.failWrites = !pendingSync
        fixture.journal.failWrites = pendingSync
        let edit = await movies.upsertRating(for: id, rating: fixture.rating("Entwurf"), context: context)
        let removal = await movies.deleteRating(for: id, reviewerId: fixture.reviewerID, context: context)
        fixture.fileAccess.failWrites = false
        fixture.journal.failWrites = false
        guard case .localFailure = edit, case .localFailure = removal else {
            Issue.record("Both failed writes must be declined locally.")
            return
        }
        #expect(movies.ratingOperationErrors[key] != nil)
        #expect(movies.ratingRestoreErrors[key] == nil)
        #expect(rig.isCurrent(submitted))
        let retained = try rig.capture().get()

        let deleted = await movies.deleteRating(for: id, reviewerId: fixture.reviewerID, context: context)
        try #require(deleted == expected)
        #expect(!rig.isCurrent(retained))
        // Validate every independent copy only after the actual deletion.
        let before = try await initial.validated()
        let accepted = try await submitted.validated()
        let unchanged = try await retained.validated()
        let current = try await rig.capture().get().validated()
        #expect(before.watched == [fixture.movie])
        #expect(accepted.watched.first?.ratings == [row])
        #expect(unchanged.watched == accepted.watched)
        #expect(current.watched == [fixture.movie])
        if pendingSync {
            let pending = try fixture.pending(movies)
            #expect(pending.map(\.mutation.operation) == [.delete])
        } else {
            #expect(movies.pendingRatingChangesCount == 0)
        }
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func restoredOverlaySurvivesInBacklogWithoutUnlockingWrites() async throws {
        let rig = try CollectionExportDurabilitySetup(pendingSync: true)
        let fixture = rig.fixture
        defer { fixture.cleanup() }
        let id = fixture.movie.id
        let row = fixture.rating("Vor dem Wechsel", updatedAt: fixture.clock.now)
        let saved = await rig.movies.upsertRating(for: id, rating: row)
        try #require(saved == .savedPendingSync)
        rig.movies.ratingSyncCoordinator?.cancelScheduledFlush()
        // A restart finds this movie only in backlog, with no embedded rating.
        try fixture.persistence.saveMoviesImmediately([], groupId: nil)
        try fixture.persistence.saveBacklogMoviesImmediately([fixture.movie], groupId: nil)
        let restarted = try CollectionExportDurabilitySetup(pendingSync: true, reusing: fixture)
        try #require(restarted.movies.backlogMovies.first?.ratings == [row])
        let pending = try fixture.pending(restarted.movies)
        try #require(pending.count == 1)
        let result = try await restarted.capture().get().validated()
        #expect(result.watched.isEmpty)
        #expect(result.backlog.map(\.id) == [id])
        #expect(result.backlog.first?.ratings == [row])
        #expect(restarted.movies.ratingEligibility(for: id) == .lockedUntilWatched)
        let edit = await restarted.movies.upsertRating(for: id, rating: fixture.rating("Gesperrt"))
        guard case .notAllowed = edit else {
            Issue.record("A restored rating must not open the backlog for edits.")
            return
        }
        let afterwards = try fixture.pending(restarted.movies)
        #expect(afterwards == pending)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func onlyActiveReadErrorsAndRepairBlockCaptureAndReuse() throws {
        let rig = try CollectionExportDurabilitySetup()
        defer { rig.fixture.cleanup() }
        let movies = rig.movies
        let active = movies.groupKey(nil)
        let other = movies.groupKey("another-group")
        movies.cacheLoadErrors[other] = "Unlesbar"
        movies.ratingRestoreErrors[other] = "Journal beschädigt"
        let source = try rig.capture().get()
        #expect(rig.isCurrent(source))
        movies.isRepairingMovieCache = true
        #expect(rig.denial == .repairingCache)
        #expect(!rig.isCurrent(source))
        movies.isRepairingMovieCache = false
        let recovered = try rig.capture().get()
        movies.ratingRestoreErrors[active] = "Journal beschädigt"
        #expect(rig.denial == .ratingRestoreFailed)
        #expect(!rig.isCurrent(recovered))
        movies.ratingRestoreErrors.removeValue(forKey: active)
        let restored = try rig.capture().get()
        movies.cacheLoadErrors[active] = "Unlesbar"
        #expect(rig.denial == .cacheLoadFailed)
        #expect(!rig.isCurrent(restored))
    }

    @Test(arguments: [false, true])
    func onlyTheStoreReopensDamagedFiles(journal: Bool) async throws {
        let rig = try CollectionExportDurabilitySetup(pendingSync: true)
        let fixture = rig.fixture
        defer { fixture.cleanup() }
        fixture.persistence.flushPendingWritesForTesting()
        let url = journal
            ? fixture.journal.base.journalURL(groupId: nil)
            : fixture.persistence.fileURLForTesting(kind: .backlogMovies, groupId: nil)
        let damage = Data([0xFF])
        try damage.write(to: url)
        let published = try await rig.capture().get().validated()
        #expect(published.watched == [fixture.movie])
        let restarted = try CollectionExportDurabilitySetup(pendingSync: true, reusing: fixture)
        let expected: CollectionExportFailure = journal ? .ratingRestoreFailed : .cacheLoadFailed
        #expect(restarted.denial == expected)
        let preserved = try Data(contentsOf: url)
        #expect(preserved == damage)
    }

    @Test func unreadableEmbeddedRatingsStayAsPublishedByTheMovieDecoder() async throws {
        let rig = try CollectionExportDurabilitySetup()
        let fixture = rig.fixture
        defer { fixture.cleanup() }
        let url = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: nil)
        let bytes = Data("""
        [{"id":"\(fixture.movie.id.uuidString)","title":"Test","year":"1998","ratings":[{}]}]
        """.utf8)
        try bytes.write(to: url)
        let restarted = try CollectionExportDurabilitySetup(reusing: fixture)
        let movie = try #require(restarted.movies.movies.first)
        #expect(movie.id == fixture.movie.id)
        #expect(movie.ratings.isEmpty)
        let published = try await restarted.capture().get().validated()
        #expect(published.watched == [movie])
        let preserved = try Data(contentsOf: url)
        #expect(preserved == bytes)
    }
}
#endif
