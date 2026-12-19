#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewModelTimeTests {
    private typealias Club = YearInReviewHistory

    @Test func aNewLocalDayIncludesTheEntireDayAndNeverMutatesTheLibrary() async throws {
        let setup = try YearInReviewModelSetup(history: false)
        defer { setup.rig.fixture.cleanup() }
        var movie = setup.rig.fixture.movie
        movie.watchedDate = Club.instant("2026-10-01T23:59:59Z")
        setup.movies.movies = [movie]
        let revision = setup.movies.libraryRevision
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let today = try await model.finishedSnapshot()
        #expect(today.currentDay == 30)
        #expect(today.currentMonth == 9)
        #expect(today.report.totals.filmCount == 0)

        setup.now = Club.instant("2026-10-01T00:00:00Z")
        #expect(model.snapshot == nil)
        model.refreshTime()
        let next = try await model.finishedSnapshot()
        #expect(next.currentDay == 1)
        #expect(next.currentMonth == 10)
        #expect(next.report.totals.filmCount == 1)
        #expect(next.report.range.upperBound == Club.instant("2026-10-02T00:00:00Z"))
        #expect(next.report.libraryRevision == revision)
        #expect(setup.movies.movies == [movie])
    }

    @Test func aZoneChangeCanMoveAFilmEvenIfTheDisplayedLocalDayIsUnchanged() async throws {
        let setup = try YearInReviewModelSetup(history: false)
        defer { setup.rig.fixture.cleanup() }
        var movie = setup.rig.fixture.movie
        movie.watchedDate = Club.instant("2025-12-31T23:30:00Z")
        setup.movies.movies = [movie]
        let probe = YearInReviewBuildProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let utc = try await model.finishedSnapshot()
        #expect(utc.years == [2026, 2025])
        #expect(utc.report.totals.filmCount == 0)
        setup.zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        #expect(model.snapshot == nil)
        model.refreshTime()
        let local = try await model.finishedSnapshot()
        #expect(local.currentDay == utc.currentDay)
        #expect(local.years == [2026])
        #expect(local.report.totals.filmCount == 1)
        #expect(local.report.range.lowerBound == Club.instant("2025-12-31T23:00:00Z"))
        #expect(local.report.range.upperBound == Club.instant("2026-09-30T22:00:00Z"))
        #expect(probe.indexes.value == 2)
        #expect(probe.reports.value == 2)
    }

    @Test func automaticYearFollowsNewYearsDayButAnExplicitCurrentYearRemainsSelected() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let automatic = setup.owner()
        let pinned = setup.owner()
        defer { automatic.close(); pinned.close() }
        automatic.start()
        pinned.start()
        let first = try await automatic.finishedSnapshot()
        let second = try await pinned.finishedSnapshot()
        #expect(first == second)
        pinned.select(year: 2026)
        await pinned.task?.value
        setup.now = Club.instant("2027-01-01T00:00:00Z")
        // Reopening an existing destination also checks the day after a background interval.
        automatic.start()
        pinned.refreshTime()
        let advanced = try await automatic.finishedSnapshot()
        let retained = try await pinned.finishedSnapshot()
        #expect(advanced.years == [2027, 2026, 2025])
        #expect(advanced.report.year == 2027)
        #expect(advanced.report.totals.filmCount == 0)
        #expect(retained.currentYear == 2027)
        #expect(retained.report.year == 2026)
        #expect(retained.report.totals.filmCount == 5)
        #expect(retained.report.range.upperBound == Club.instant("2027-01-01T00:00:00Z"))
        #expect(retained.fallbackFromYear == nil)
    }

    @Test func aDayChangeBeforeCommitRejectsAHeldReportEvenBeforeTheNotification() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewBuildProbe().work(holdReport: gate))
        defer { model.close() }
        model.start()
        let old = try #require(model.task)
        try await dataSafetyEventually("The report must have captured the old day.") { gate.isHolding }
        setup.now = Club.instant("2026-10-01T12:00:00Z")
        gate.release()
        await old.value
        #expect(model.snapshot?.currentDay != 30)
        model.refreshTime()
        let fresh = try await model.finishedSnapshot()
        #expect(fresh.currentMonth == 10)
        #expect(fresh.currentDay == 1)
    }
}
#endif
