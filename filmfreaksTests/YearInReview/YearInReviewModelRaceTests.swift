#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewModelRaceTests {
    private typealias Club = YearInReviewHistory

    @Test func cancellationCheckpointsAbortBothExpensiveStagesBeforeReturningPartialResults() throws {
        let source = try Club.source()
        var indexSteps = 0
        do {
            _ = try source.index(calendar: Club.calendar) {
                indexSteps += 1
                if indexSteps == 3 { throw CancellationError() }
            }
            Issue.record("The cancelled index must not be returned.")
        } catch is CancellationError {
            #expect(indexSteps == 3)
        }

        let index = source.index(calendar: Club.calendar)
        var reportSteps = 0
        do {
            _ = try YearInReviewClubCalculator.calculate(index: index, year: 2026, period: .selected) {
                reportSteps += 1
                if reportSteps == 3 { throw CancellationError() }
            }
            Issue.record("The cancelled club report must not be returned.")
        } catch is CancellationError {
            #expect(reportSteps == 3)
        }
    }

    @Test func aHeldIndexCannotReplaceTheNextCombinedMovieAndRosterPublication() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = YearInReviewBuildProbe()
        let model = setup.owner(work: probe.work(holdIndex: gate))
        defer { model.close() }
        model.start()
        let old = try #require(model.task)
        try await dataSafetyEventually("The index must wait with the original input.") { gate.isHolding }
        let generation = model.generation
        let overlap = try #require(setup.movies.movies.first { $0.id == Club.id(11) })
        setup.movies.backlogMovies = [overlap]
        #expect(model.generation != generation)
        setup.movies.movies.removeAll { $0.id == Club.id(15) }
        setup.users.users = [Club.b]
        #expect(model.snapshot == nil)
        try await dataSafetyEventually("A newer generation must bypass the stale index.") {
            model.snapshot != nil
        }
        let latest = try await model.finishedSnapshot()
        #expect(latest.report.totals.filmCount == 3)
        #expect(latest.report.totals.contributionCount == 2)
        #expect(latest.report.totals.average == 8.5)
        #expect(latest.leadingMemberName == "B")
        #expect(probe.indexes.value == 2)
        gate.release()
        await old.value
        #expect(model.snapshot == latest)
        #expect(probe.indexes.value == 2)
    }

    @Test func rosterChangesRevokeOldLabelsWithoutChangingTheMovieRevision() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewBuildProbe().work(holdReport: gate))
        defer { model.close() }
        model.start()
        let previous = try #require(model.task)
        try await dataSafetyEventually("The old profile must already be in the held report.") { gate.isHolding }
        let revision = setup.movies.libraryRevision
        setup.users.users = [User(id: Club.a.id, name: "Alex"), Club.b, Club.c]
        try await dataSafetyEventually("The new label must be visible independently.") {
            model.snapshot?.leadingMemberName == "Alex"
        }
        let renamed = try await model.finishedSnapshot()
        #expect(renamed.report.libraryRevision == revision)
        let menu = model.generation
        gate.release()
        await previous.value
        #expect(model.snapshot == renamed)

        setup.users.users = [Club.b, Club.c]
        #expect(model.snapshot == nil)
        model.select(year: 2025, generation: menu)
        let reduced = try await model.finishedSnapshot()
        #expect(reduced.report.year == 2026)
        model.select(year: 2025, generation: menu)
        #expect(model.snapshot == reduced)
        #expect(reduced.report.libraryRevision == revision)
        #expect(reduced.report.totals.contributionCount == 6)
        #expect(reduced.report.totals.activeMemberCount == 2)
        #expect(reduced.leadingMemberName == nil)
        // The group string itself is not published. Its activation is.
        setup.users.currentGroupId = "review-b"
        #expect(model.snapshot == nil)
        await model.task?.value
        #expect(model.visiblePhase == .unavailable)
        setup.users.currentGroupId = setup.movies.currentGroupId
        let reactivated = try await model.finishedSnapshot()
        #expect(reactivated.report.scope.memberActivationID == setup.users.groupActivationID)
        #expect(reactivated.report.scope.memberActivationID != reduced.report.scope.memberActivationID)
        #expect(reactivated.report.totals == reduced.report.totals)
    }

    @Test func aLaterYearSelectionWinsEvenIfAnOlderReportIgnoresCancellation() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = YearInReviewBuildProbe()
        let model = setup.owner(work: probe.work(holdReport: gate, onlyForYear: 2025))
        defer { model.close() }
        model.start()
        let first = try await model.finishedSnapshot()
        model.select(year: 2025)
        let old = try #require(model.task)
        try await dataSafetyEventually("The previous year must still be held.") { gate.isHolding }
        #expect(model.snapshot == nil)
        model.select(year: 2026)
        try await dataSafetyEventually("The latest choice must publish before releasing the older one.") {
            model.snapshot?.report.year == 2026
        }
        gate.release()
        await old.value
        #expect(model.snapshot == first)
        #expect(probe.indexes.value == 1)
    }

    @Test func returningToTheSameGroupDoesNotLendTheOldDestinationNewRights() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let owner = setup.owner(work: YearInReviewBuildProbe().work(holdReport: gate))
        defer { owner.close() }
        let movies = setup.movies
        let original = movies.ratingWriteContext
        owner.start()
        let old = try #require(owner.task)
        try await dataSafetyEventually("Hold the first group's response across reactivation.") { gate.isHolding }
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: original.groupId, name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        #expect(movies.ratingWriteContext != original)
        let next = setup.owner()
        defer { next.close() }
        next.start()
        let current = try await next.finishedSnapshot()
        #expect(current.report.scope.context == movies.ratingWriteContext)
        #expect(current.report.totals.filmCount == 5)
        gate.release()
        await old.value
        owner.retry()
        await owner.task?.value
        #expect(owner.visiblePhase == .unavailable)
        #expect(next.snapshot == current)
    }
}
#endif
