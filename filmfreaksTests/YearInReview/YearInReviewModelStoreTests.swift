#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewModelStoreTests {
    private typealias Club = YearInReviewHistory

    @Test func offlineWritesAppearOnlyAfterLocalAcceptanceIncludingDeletion() async throws {
        let setup = try YearInReviewModelSetup(history: false, pendingSync: true)
        let fixture = setup.rig.fixture
        defer { fixture.cleanup() }
        var film = fixture.movie
        film.watchedDate = setup.now
        let movies = setup.movies
        movies.movies = [film]
        let context = movies.ratingWriteContext
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        #expect(initial.report.totals.filmCount == 1)
        #expect(initial.report.totals.contributionCount == 0)
        #expect(!fixture.network.online)

        let save = await movies.upsertRating(for: film.id, rating: fixture.rating("Offline"), context: context)
        try #require(save == .savedPendingSync)
        let saved = try await model.finishedSnapshot()
        #expect(saved.report.totals.average == 10)
        #expect(saved.leadingMemberName == "Marc")

        fixture.journal.failWrites = true
        let failure = await movies.deleteRating(for: film.id, reviewerId: fixture.reviewerID, context: context)
        fixture.journal.failWrites = false
        guard case .localFailure = failure else {
            Issue.record("A failed journal write must reject the deletion.")
            return
        }
        let retained = try await model.finishedSnapshot()
        #expect(retained == saved)
        let delete = await movies.deleteRating(for: film.id, reviewerId: fixture.reviewerID, context: context)
        try #require(delete == .savedPendingSync)
        let deleted = try await model.finishedSnapshot()
        #expect(deleted.report.totals == initial.report.totals)
        #expect(deleted.leadingMemberName == nil)
        let pending = try fixture.pending(movies, groupId: context.groupId)
        #expect(pending.map(\.mutation.operation) == [.delete])
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    @Test func aCorruptCacheIsUnavailableUntilTheStorePublishesRecovery() async throws {
        let setup = try YearInReviewModelSetup()
        let fixture = setup.rig.fixture
        defer { fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let before = try await model.finishedSnapshot()
        let group = setup.movies.currentGroupId
        fixture.persistence.flushPendingWritesForTesting()
        let url = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: group)
        let pristine = try Data(contentsOf: url)
        let damaged = Data([0xFF])
        try damaged.write(to: url)
        #expect(model.snapshot == before)
        setup.reload()
        #expect(model.snapshot == nil)
        await model.task?.value
        #expect(model.visiblePhase == .unavailable)
        let remaining = try Data(contentsOf: url)
        #expect(remaining == damaged)
        setup.movies.isRepairingMovieCache = true
        try pristine.write(to: url)
        setup.reload()
        await model.task?.value
        #expect(model.visiblePhase == .unavailable)
        setup.movies.isRepairingMovieCache = false
        let restored = try await model.finishedSnapshot()
        #expect(restored.report.totals == before.report.totals)
        #expect(restored.report.scope == before.report.scope)
        #expect(restored.report.libraryRevision != before.report.libraryRevision)
    }

    @Test func liveReadErrorsAndMissingMemberContextBlockDisplayAndYearActionsImmediately() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let movies = setup.movies
        let key = movies.groupKey(movies.currentGroupId)
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let before = try await model.finishedSnapshot()
        #expect(before.years == [2026, 2025])

        movies.ratingRestoreErrors[key] = "Unlesbar"
        #expect(model.visiblePhase == .unavailable)
        model.select(year: 2025)
        #expect(model.snapshot == nil)
        movies.ratingRestoreErrors.removeValue(forKey: key)
        movies.cacheLoadErrors[key] = "Unlesbar"
        #expect(model.visiblePhase == .unavailable)
        movies.cacheLoadErrors.removeValue(forKey: key)
        setup.users.activeRefreshContext = nil
        #expect(model.visiblePhase == .unavailable)
        model.select(year: 2025)
        #expect(model.snapshot == nil)
        setup.users.activeRefreshContext = movies.ratingWriteContext
        model.retry()
        let restored = try await model.finishedSnapshot()
        #expect(restored.report.year == 2026)
        #expect(restored.report.totals == before.report.totals)

        // A non-published read failure must reject the commit itself. Restoring
        // access afterwards cannot make the discarded result reappear.
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let pending = setup.owner(work: YearInReviewBuildProbe().work(holdReport: gate))
        defer { pending.close() }
        pending.start()
        let old = try #require(pending.task)
        try await dataSafetyEventually("Hold the report until the restore failure.") { gate.isHolding }
        movies.ratingRestoreErrors[key] = "Unlesbar"
        gate.release()
        await old.value
        movies.ratingRestoreErrors.removeValue(forKey: key)
        #expect(pending.visiblePhase == .unavailable)
    }

    @Test func priorYearsRemainSelectableWithoutCurrentFilmsAndDateCorrectionExplainsFallback() async throws {
        let setup = try YearInReviewModelSetup(history: false)
        defer { setup.rig.fixture.cleanup() }
        let movies = setup.movies
        var film = setup.rig.fixture.movie
        film.watchedDate = Club.instant("2025-11-18T12:00:00Z")
        movies.movies = [film]
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let empty = try await model.finishedSnapshot()
        #expect(empty.years == [2026, 2025])
        #expect(empty.report.totals.filmCount == 0)
        model.select(year: 2025)
        let earlier = try await model.finishedSnapshot()
        #expect(earlier.report.totals.filmCount == 1)
        #expect(earlier.fallbackFromYear == nil)
        film.watchedDate = nil
        movies.movies = [film]
        #expect(model.snapshot == nil)
        let corrected = try await model.finishedSnapshot()
        #expect(corrected.years == [2026])
        #expect(corrected.report.year == 2026)
        #expect(corrected.fallbackFromYear == 2025)
        #expect(corrected.report.totals.filmCount == 0)
        #expect(corrected.report.undatedClubFilmCount == 1)

        film.watchedDate = Club.instant("2025-11-18T12:00:00Z")
        movies.movies = [film]
        let restored = try await model.finishedSnapshot()
        #expect(restored.years == [2026, 2025])
        #expect(restored.report.year == 2026)
        #expect(restored.fallbackFromYear == nil)
    }
}
#endif
